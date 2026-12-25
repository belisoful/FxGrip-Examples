//
//  FxGradientCheckerboard.m
//  PlugIn
//
//  Created by Apple on 3/19/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxGradientCheckerboard.h"

enum {
    kCB_CheckerSize = 1,
    kCB_CheckerColor1,
    kCB_CheckerColor2,
    kCB_Gradient,
    kCB_UseGradient,
    kCB_ImageOrigin,
    kCB_ImageSize
};

@implementation FxGradientCheckerboard

- (nullable instancetype)initWithAPIManager:(id<PROAPIAccessing>)newApiManager;
{
    self = [super initWithAPIManager:newApiManager];
    
    if (self != nil)
    {
        self.mayRemapTime = NO;
    }
    
    return self;
}

// FxGradientCheckerboard.metal declares the parameters and draws the checkers
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[FxGradientCheckerboard class]] URLForResource:@"FxGradientCheckerboard"
                                                                             withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

// The image origin and size are render values, so they get no control in the inspector
- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
    NSMutableArray* parameters  = [super parametersConfiguration];
    [parameters filterUsingPredicate:[NSPredicate predicateWithFormat:@"id < %d", kCB_ImageOrigin]];
    return parameters;
}

// The "Use Gradient for Color 2" checkbox names this method as its selector
- (BOOL)manageUseGradient:(FxParameterId)paramID
                   atTime:(CMTime)time
                    error:(NSError * _Nullable *)error
{
    BOOL    useGradient = [(FxGripToggleParameter *)self[paramID] valueAtTime:time];
    self[kCB_CheckerColor2].flagDisabled = useGradient;
    self[kCB_Gradient].flagDisabled = !useGradient;
    
    return YES;
}

- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
                sourceImages:(NSArray<FxImageTile *> *)sourceImages
            destinationImage:(FxImageTile*)destinationImage
                 pluginCoder:(NSCoder *)pluginCoder
                      atTime:(CMTime)renderTime
                       error:(NSError * _Nullable *)outError
{
    *destinationImageRect = kFxRect_Infinite;
    
    return YES;
}

- (BOOL)sourceTileRect:(FxRect *)sourceTileRect
      sourceImageIndex:(NSUInteger)sourceImageIndex
          sourceImages:(NSArray<FxImageTile *> *)sourceImages
   destinationTileRect:(FxRect)destinationTileRect
      destinationImage:(FxImageTile *)destinationImage
           pluginCoder:(NSCoder *)pluginCoder
                atTime:(CMTime)renderTime
                 error:(NSError * _Nullable *)outError
{
    *sourceTileRect = kFxRect_Empty;
    
    return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                  sourceImages:(NSArray<FxImageTile *> *)sourceImages
                   pluginCoder:(NSCoder *)pluginCoder
                        atTime:(CMTime)renderTime
                         error:(NSError * _Nullable *)outError
{
    FxGripShaderValues* values  = [pluginCoder decodeObjectOfClass:[FxGripShaderValues class]
                                                            forKey:kFxGripShaderValuesCoderKey];
    FxRect              bounds  = destinationImage.imagePixelBounds;
    [values setComponents:@[ @(bounds.left), @(bounds.bottom) ] forKey:@"imageOrigin"];
    [values setComponents:@[ @(bounds.right - bounds.left), @(bounds.top - bounds.bottom) ] forKey:@"imageSize"];
    
    return [self.shaderPipeline renderDestinationImage:destinationImage
                                          sourceImages:sourceImages
                                         keyedTextures:@{ @"gradient" : [pluginCoder decodeGradientAtIndex:kCB_Gradient
                                                                                                    device:destinationImage.device] }
                                                values:values
                                         hostPrimaries:kFxColorPrimaries_Rec709
                                             colorInfo:self.desiredProcessingColorInfo
                                                 error:outError];
}

@end
