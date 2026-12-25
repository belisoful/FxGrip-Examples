//
//  FxBrightnessAnalysis.m
//  PlugIn
//
//  Created by Apple on 9/11/19.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxBrightnessAnalysis.h"

enum Param {
    kParam_StartAnalysis = 1,
    kParam_Brightness    = 2,
    kParam_Backwards     = 4,
    kParam_Location      = 5,
    kParam_UseImageWell  = 6,
    kParam_ImageWell     = 7,
    kParam_FirstShaderValue = 8
};

enum ParamLocation {
    kParamLocation_GPU = 0,
    kParamLocation_CPU = 1
};

@implementation FxBrightnessAnalysis

- (nullable instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager {
    self = [super initWithAPIManager:apiManager];
    if (self != nil)
    {
        self.mayRemapTime = NO;
        self.changesOutputSize = NO;
        self.pixelTransformSupport = kFxPixelTransform_Full;
    }
    
    return self;
}

// FxBrightnessAnalysis.metal declares the parameters and scales the luminance
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[FxBrightnessAnalysis class]] URLForResource:@"FxBrightnessAnalysis"
                                                                           withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

// The luminance conversions are render values, so they get no controls in the inspector
- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
    NSMutableArray* parameters  = [super parametersConfiguration];
    [parameters filterUsingPredicate:[NSPredicate predicateWithFormat:@"id < %d", kParam_FirstShaderValue]];
    return parameters;
}

// The "Analyze Image Well" checkbox names this method as its selector
- (BOOL)manageImageWell:(FxParameterId)paramID
                 atTime:(CMTime)time
                  error:(NSError * _Nullable *)error
{
    self[kParam_ImageWell].flagHidden = ![(FxGripToggleParameter *)self[paramID] valueAtTime:time];
    return YES;
}

// The "Start Analysis" button names this method as its selector
- (void)clickStartAnalysis
{
    // If analysis isn't already happening, start it. If it is already happening, just
    // continue on.
    FxAnalysisState currentState = self.analysisState;
    if ((currentState == kFxAnalysisState_AnalysisStarted) || (currentState == kFxAnalysisState_AnalysisRequested))
    {
        return;
    }
    
    BOOL    backwards       = [(FxGripToggleParameter *)self[kParam_Backwards] valueAtTime:kCMTimeZero];
    BOOL    useImageWell    = [(FxGripToggleParameter *)self[kParam_UseImageWell] valueAtTime:kCMTimeZero];
    int     menuItem        = [(FxGripMenuParameter *)self[kParam_Location] valueAtTime:kCMTimeZero];
    FxAnalysisLocation location = (menuItem == kParamLocation_GPU) ? kFxAnalysisLocation_GPU : kFxAnalysisLocation_CPU;
    
    id<FxAnalysisAPI_v2>    analysisAPI = self.apiManager.analysisAPIv2;
    NSError*    err     = nil;
    BOOL        started = NO;
    if (useImageWell)
    {
        started = backwards ? [analysisAPI startBackwardAnalysis:location ofParameter:kParam_ImageWell error:&err]
                            : [analysisAPI startForwardAnalysis:location ofParameter:kParam_ImageWell error:&err];
    }
    else
    {
        started = backwards ? [self startBackwardAnalysisAtLocation:location error:&err]
                            : [self startForwardAnalysisAtLocation:location error:&err];
    }
    if (!started)
    {
        NSLog (@"Analysis failed to start due to error: %@", err);
    }
}

// FxGrip stores the number this returns with the frame, and saves the numbers with the document
- (id<NSSecureCoding, NSCopying>)analyzeImageTile:(FxImageTile *)frame
                                           atTime:(CMTime)frameTime
                                       frameIndex:(NSInteger)frameIndex
                                            error:(NSError * _Nullable *)error
{
    double  red, green, blue;
    if (![FxBrightnessAnalysis averageColorOfImageTile:frame red:&red green:&green blue:&blue alpha:NULL])
    {
        return nil;
    }
    
    Matrix44Data*   rgbToYCbCr  = [[self.apiManager.colorGamutAPIv2 colorMatrixFromDesiredRGBToYCbCr] matrix];
    return @((*rgbToYCbCr)[0][0] * red + (*rgbToYCbCr)[0][1] * green + (*rgbToYCbCr)[0][2] * blue);
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
    FxGripShaderValues* values  = [super shaderValuesAtTime:renderTime];
    
    // Change the desired brightness into the change this frame needs
    double  frameBrightness = [(NSNumber *)[self analysisRecordAtTime:renderTime] doubleValue];
    double  desired         = [[values componentsForKey:@"brightness"].firstObject doubleValue];
    [values setDouble:(frameBrightness == 0.0) ? 1.0 : desired / frameBrightness forKey:@"brightness"];
    
    // The Y' row of one matrix and the Y' column of the other
    Matrix44Data*   toYCbCr = [[self.apiManager.colorGamutAPIv2 colorMatrixFromDesiredRGBToYCbCr] matrix];
    Matrix44Data*   toRGB   = [[self.apiManager.colorGamutAPIv2 colorMatrixFromYCbCrToDesiredRGB] matrix];
    [values setComponents:@[ @((*toYCbCr)[0][0]), @((*toYCbCr)[0][1]), @((*toYCbCr)[0][2]), @((*toYCbCr)[0][3]) ]
                   forKey:@"rgbToLuminance"];
    [values setComponents:@[ @((*toRGB)[0][0]), @((*toRGB)[1][0]), @((*toRGB)[2][0]) ]
                   forKey:@"luminanceToRGB"];
    
    return values;
}

@end
