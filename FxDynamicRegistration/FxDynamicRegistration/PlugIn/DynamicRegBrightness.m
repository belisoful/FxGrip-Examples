//
//  FxTileableRemoteBrightness.m
//  PlugIn
//
//  Created by Apple on 12/15/17.
//  Copyright © 2018-2023 Apple Inc. All rights reserved.

#import "DynamicRegBrightness.h"


enum {
    kBrightnessID   = 1,
    kPresetID
};

enum {
    kPreset_Custom  = 0,
    kPreset_Divider,
    kPreset_FadeToBlack,
    kPreset_FadeFromBlack,
    kPreset_DipToBlack,
    kPreset_DipToWhite
};

// The brightness values of each preset, spread evenly over the effect's duration
static const struct {
    int     count;
    double  values[3];
} kPresetKeyframes[] = {
    [kPreset_FadeToBlack]   = { 2, { 1.0, 0.0 } },
    [kPreset_FadeFromBlack] = { 2, { 0.0, 1.0 } },
    [kPreset_DipToBlack]    = { 3, { 1.0, 0.0, 1.0 } },
    [kPreset_DipToWhite]    = { 3, { 1.0, 100.0, 1.0 } },
};


@implementation DynamicRegBrightness

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
    return @{
        @"className" : @"DynamicRegBrightness",
        @"displayName" : @"Dynamic Registration Brightness Filter",
        @"group" : @"29CB3EBF-60C2-4634-B29C-11C6FE8C9E9E",
        @"groupName" : @"Examples",
        @"infoString" : @"A brightness filter\nbut in a dynamic-\nregistration XPC!",
        @"protocolNames" : @[ @"FxFilter" ],
        @"uuid" : @"BE214572-76C8-43D7-911D-25FD3005BFEC",
        @"version" : @"1",
    };
}

- (nullable instancetype)initWithAPIManager:(id<PROAPIAccessing>)newApiManager
{
    self = [super initWithAPIManager:newApiManager];
    
    if (self != nil)
    {
        self.mayRemapTime = NO;
        self.changesOutputSize = NO;
        self.pixelTransformSupport = kFxPixelTransform_Full;
    }
    
    return self;
}

// FxTileableRemoteBrightness.metal declares both parameters and draws the frame
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[DynamicRegBrightness class]] URLForResource:@"FxTileableRemoteBrightness"
                                                                           withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

// Called when the Presets menu changes; the menu's "selector" names this method
- (BOOL)managePreset:(FxParameterId)paramID
              atTime:(CMTime)time
               error:(NSError * _Nullable *)error
{
    FxGripFloatParameter*   brightness  = (FxGripFloatParameter *)self [ kBrightnessID ];
    int                     preset      = [(FxGripMenuParameter *)self [ kPresetID ] valueAtTime:time];
    id<FxKeyframeAPI_v3>    keyframeAPI = self.apiManager.keyframeAPIv3;
    
    CMTime  startTime   = kCMTimeInvalid;
    CMTime  duration    = kCMTimeInvalid;
    [self.apiManager.timingAPIv4 startTimeForEffect:&startTime];
    [self.apiManager.timingAPIv4 durationTimeForEffect:&duration];
    
    if (preset == kPreset_Divider)
    {
        return YES;
    }
    
    [self.apiManager.undoAPIv1 startUndoGroup:@"Change Preset"];
    [keyframeAPI removeAllKeyframesForParameter:kBrightnessID
                                     andChannel:0];
    
    if (preset == kPreset_Custom)
    {
        [brightness setValue:1.0 atTime:time];
    }
    else
    {
        FxKeyframe keyframe;
        FxInitKeyframe(keyframe, kFxKeyframe_V3);
        keyframe.segmentStyle = kFxKeyframeSegmentStyle_EaseOutCurrentEaseInNext;
        
        int count = kPresetKeyframes [ preset ].count;
        for (int i = 0; i < count; i++)
        {
            keyframe.time = CMTimeAdd(startTime, CMTimeMultiplyByRatio(duration, i, count - 1));
            [keyframeAPI addKeyframe:&keyframe
                         toParameter:kBrightnessID
                          andChannel:0];
            [brightness setValue:kPresetKeyframes [ preset ].values [ i ] atTime:keyframe.time];
        }
    }
    
    [self.apiManager.undoAPIv1 endUndoGroup];
    
    return YES;
}

@end
