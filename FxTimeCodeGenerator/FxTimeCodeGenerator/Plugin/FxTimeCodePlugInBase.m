//
//  FxTimeCodePlugInBase.m
//  XPC Service
//
//  Created by Apple on 6/11/24.
//  Copyright © 2024 Apple Inc. All rights reserved.
//

#import "FxTimeCodePlugInBase.h"

static NSString* const  kTC_TextKey = @"TimeCode";

@implementation FxTimeCodePlugInBase

- (nullable instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
    self = [super initWithAPIManager:apiManager];
    
    if (self != nil)
    {
        self.variesWhenParamsAreStatic = YES;
        self.mayRemapTime = NO;
    }
    
    return self;
}

- (BOOL)hostIsMotion
{
    return [[FxGripPrincipalDelegate sharedInstance] hostIsMotion];
}

// FxTimeCode.metal declares the parameters and draws the background of the text over the input
- (NSString *)shaderResourceName
{
    return @"FxTimeCode";
}

// The rectangles are render values, so they get no controls in the inspector
- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
    NSMutableArray* parameters  = [super parametersConfiguration];
    [parameters filterUsingPredicate:[NSPredicate predicateWithFormat:@"id < %d", kTC_FirstShaderValue]];
    return parameters;
}

- (NSString *)timeCodeAtTime:(CMTime)renderTime
{
    // Subclasses must override this method
    return @"";
}

- (NSString *)timeCodeAtMenuRateForTime:(CMTime)renderTime
                              dropFrame:(BOOL)dropFrame
{
    FxGripFrameRate rate    = [(FxGripMenuParameter *)self[kTC_FrameRate] valueAtTime:renderTime];
    
    // Note that technically footage can be 29.97, 59.94 or 119.88 and *not* be set to display
    // its timecode in drop frame. But for our purposes we're going to assume that in Motion
    // if the footage is one of those 3 speeds we should consider it to be drop frame.
    if (self.hostIsMotion)
    {
        dropFrame = [FxGripTimecode rateSupportsDropFrame:rate];
    }
    return [FxGripTimecode stringForTime:renderTime
                           frameDuration:[FxGripTimecode frameDurationForRate:rate]
                               dropFrame:dropFrame];
}

- (BOOL)pluginCoder:(NSCoder *)coder
             atTime:(CMTime)renderTime
            quality:(FxQuality)qualityLevel
              error:(NSError * _Nullable *)error
{
    FxGripColor color   = [(FxGripColorParameter *)self[kTC_Color] valueAtTime:renderTime];
    color.r *= color.a;
    color.g *= color.a;
    color.b *= color.a;
    
    // Tight lines fit the ascent and descent of the font, with no extra leading
    NSAttributedString* text    = [FxGripTextImage attributedStringWithText:[self timeCodeAtTime:renderTime]
                                                                   fontName:[(FxGripFontMenuParameter *)self[kTC_Font] valueAtTime:renderTime]
                                                                   fontSize:[(FxGripFloatParameter *)self[kTC_Size] valueAtTime:renderTime]
                                                                      color:color
                                                                 tightLines:YES];
    [coder encodeObject:text forKey:kTC_TextKey];
    
    return [super pluginCoder:coder atTime:renderTime quality:qualityLevel error:error];
}

- (CGRect)textRectForImage:(FxImageTile *)image
               pluginCoder:(NSCoder *)pluginCoder
{
    NSAttributedString* text    = [pluginCoder decodeObjectOfClass:[NSAttributedString class] forKey:kTC_TextKey];
    FxGripShaderValues* values  = [pluginCoder decodeObjectOfClass:[FxGripShaderValues class]
                                                            forKey:kFxGripShaderValuesCoderKey];
    NSArray<NSNumber *>*    location    = [values componentsForKey:@"location"];
    
    // Accounts for resolution, pixel aspect, fields, etc.
    return [image fxg_pixelRectForAttributedString:text
                                   centeredAtPoint:CGPointMake(location[0].doubleValue, location[1].doubleValue)];
}

- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
                sourceImages:(NSArray<FxImageTile *> *)sourceImages
            destinationImage:(FxImageTile *)destinationImage
                 pluginCoder:(NSCoder *)pluginCoder
                      atTime:(CMTime)renderTime
                       error:(NSError * _Nullable *)outError
{
    *destinationImageRect = sourceImages [ 0 ].imagePixelBounds;
    return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                         input:(nullable FxImageTile *)input
                     inputRect:(CGRect)inputRect
                      textRect:(CGRect)textRect
                   pluginCoder:(NSCoder *)pluginCoder
                         error:(NSError * _Nullable *)outError
{
    FxGripShaderValues* values  = [pluginCoder decodeObjectOfClass:[FxGripShaderValues class]
                                                            forKey:kFxGripShaderValuesCoderKey];
    [values setComponents:@[ @(inputRect.origin.x), @(inputRect.origin.y), @(inputRect.size.width), @(inputRect.size.height) ]
                   forKey:@"inputRect"];
    [values setComponents:@[ @(textRect.origin.x), @(textRect.origin.y), @(textRect.size.width), @(textRect.size.height) ]
                   forKey:@"textRect"];
    
    // The shader draws the input and the background, and the text goes on top
    return [self.shaderPipeline renderDestinationImage:destinationImage
                                          sourceImages:(input != nil) ? @[ input ] : @[]
                                         keyedTextures:nil
                                                values:values
                                         hostPrimaries:kFxColorPrimaries_Rec709
                                             colorInfo:self.desiredProcessingColorInfo
                                                 error:outError]
        && [destinationImage fxg_drawAttributedString:[pluginCoder decodeObjectOfClass:[NSAttributedString class] forKey:kTC_TextKey]
                                          inPixelRect:textRect
                                            colorInfo:self.desiredProcessingColorInfo
                                                error:outError];
}

@end
