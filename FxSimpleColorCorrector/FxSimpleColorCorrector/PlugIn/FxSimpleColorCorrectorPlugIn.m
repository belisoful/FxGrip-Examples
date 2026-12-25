//
//  FxSimpleColorCorrectorPlugIn.m
//  PlugIn
//
//  Created by Apple on 10/17/18.
//  Copyright © 2018-2023 Apple Inc. All rights reserved.
//

#import "FxSimpleColorCorrectorPlugIn.h"
#import "FxSimpleColorCorrectorHSVTools.h"
#import "FxSimpleColorCorrectorView.h"
#import "FxHueSaturation.h"

@implementation FxSimpleColorCorrectorPlugIn

//---------------------------------------------------------
// initWithAPIManager:
//
// This method is called when a plug-in is first loaded, and
// is a good point to conduct any checks for anti-piracy or
// system compatibility. Returning NULL means that a plug-in
// chooses not to be accessible for some reason.
//---------------------------------------------------------

- (nullable instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
    self = [super initWithAPIManager:apiManager];

    if (self != nil)
    {
        self.mayRemapTime = NO;
        self.changesOutputSize = NO;
        self.pixelTransformSupport = kFxPixelTransform_Full;
        [self registerParameterType:[FxHueSaturationParameter class]];
    }
    
    return self;
}

// Look the parameter names up in Localizable.strings
- (BOOL)isInternationalized
{
    return YES;
}

// Keep a list of the instances for the "Next Instance" and "Previous Instance" buttons
- (BOOL)isTrackingInstances
{
    return YES;
}

- (NSMutableArray<id<FxGripExtension>> *)loadExtensions
{
    NSMutableArray* extensions  = [super loadExtensions];
    [extensions addObject:[self newWindowExtension]];
    return extensions;
}

// FxSimpleColorCorrector.metal declares the parameters and multiplies by the color
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[self class]] URLForResource:@"FxSimpleColorCorrector"
                                                           withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

// The color is a render value, so it gets no control in the inspector
- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
    NSMutableArray* parameters  = [super parametersConfiguration];
    [parameters filterUsingPredicate:[NSPredicate predicateWithFormat:@"id <= %d", SCC_CloseWindow]];
    return parameters;
}

// The buttons name the next four methods as their selectors
- (void)clickShowWindow
{
    self.windowExtension.contentView = [self createViewForParameterID:SCC_HueSaturation];
    [self.windowExtension presentWindowOfSize:CGSizeMake(kColorWheelSize, kColorWheelSize)
                                   completion:^(NSView *parentView, NSError *error) {
        if (parentView == nil)
        {
            NSLog (@"Error creating new remote window: %@", error);
        }
    }];
}

- (void)clickCloseWindow
{
    [self.windowExtension closeWindow];
}

- (void)clickNextInstance
{
    [self movePlayheadToTime:[self.instanceTracker startTimeOfNextEffect:self]];
}

- (void)clickPreviousInstance
{
    [self movePlayheadToTime:[self.instanceTracker startTimeOfPreviousEffect:self]];
}

- (void)movePlayheadToTime:(CMTime)time
{
    if (CMTIME_IS_VALID(time))
    {
        NSError*    error   = nil;
        [self.apiManager.commandAPIv2 movePlayheadToTime:time
                                                   error:&error];
    }
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
    FxGripShaderValues* values  = [super shaderValuesAtTime:renderTime];
    
    FxHueSaturation*    hueSat  = (FxHueSaturation *)[(FxHueSaturationParameter *)self[SCC_HueSaturation] valueAtTime:renderTime];
    double  value   = [[values componentsForKey:@"value"].firstObject doubleValue];
    double  red = 0.0;
    double  green = 0.0;
    double  blue = 0.0;
    HSVToRGB(hueSat.hue, hueSat.saturation, value, &red, &green, &blue);
    [values setComponents:@[ @(red), @(green), @(blue), @1.0 ]
                   forKey:@"color"];
    
    return values;
}

@end
