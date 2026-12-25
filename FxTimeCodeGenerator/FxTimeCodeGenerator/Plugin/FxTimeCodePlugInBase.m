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

// FxTimeCode.metal declares the parameters and draws the text over the input
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[FxTimeCodePlugInBase class]] URLForResource:@"FxTimeCode"
                                                                           withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

// The text and the rectangles are render values, so they get no controls in the inspector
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
    NSString*   fontName    = [(FxGripFontMenuParameter *)self[kTC_Font] valueAtTime:renderTime];
    double      fontSize    = [(FxGripFloatParameter *)self[kTC_Size] valueAtTime:renderTime];
    FxGripColor color       = [(FxGripColorParameter *)self[kTC_Color] valueAtTime:renderTime];
    NSFont*     font        = [NSFont fontWithName:fontName size:fontSize] ?: [NSFont systemFontOfSize:fontSize];
    
    // Fit the line to the ascent and descent of the font, with no extra leading
    NSMutableParagraphStyle*    style   = [[NSMutableParagraphStyle alloc] init];
    style.minimumLineHeight = style.maximumLineHeight = font.ascender - font.descender;
    
    NSDictionary*   attributes  = @{
        NSFontAttributeName : font,
        NSParagraphStyleAttributeName : style,
        NSForegroundColorAttributeName : [NSColor colorWithSRGBRed:color.r * color.a
                                                             green:color.g * color.a
                                                              blue:color.b * color.a
                                                             alpha:color.a]
    };
    [coder encodeObject:[[NSAttributedString alloc] initWithString:[self timeCodeAtTime:renderTime]
                                                        attributes:attributes]
                 forKey:kTC_TextKey];
    
    return [super pluginCoder:coder atTime:renderTime quality:qualityLevel error:error];
}

- (CGRect)textRectForImage:(FxImageTile *)image
               pluginCoder:(NSCoder *)pluginCoder
{
    NSAttributedString* text    = [pluginCoder decodeObjectOfClass:[NSAttributedString class] forKey:kTC_TextKey];
    FxGripShaderValues* values  = [pluginCoder decodeObjectOfClass:[FxGripShaderValues class]
                                                            forKey:kFxGripShaderValuesCoderKey];
    NSArray<NSNumber *>*    location    = [values componentsForKey:@"location"];
    
    // Account for resolution, pixel aspect, fields, etc.
    Matrix44Data*   pixelTransform  = [[image pixelTransform] matrix];
    CGSize  size    = [text boundingRectWithSize:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)
                                         options:NSStringDrawingUsesLineFragmentOrigin
                                         context:nil].size;
    size.width *= (*pixelTransform)[0][0];
    size.height *= (*pixelTransform)[1][1];
    
    FxRect  bounds  = image.imagePixelBounds;
    return CGRectMake(bounds.left + location[0].doubleValue * (bounds.right - bounds.left) - size.width / 2.0,
                      bounds.bottom + location[1].doubleValue * (bounds.top - bounds.bottom) - size.height / 2.0,
                      size.width, size.height);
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
    NSAttributedString* text    = [pluginCoder decodeObjectOfClass:[NSAttributedString class] forKey:kTC_TextKey];
    id<MTLTexture>  textTexture = [FxGripTextImage textureForAttributedString:text
                                                                      padding:0
                                                                       device:destinationImage.device];
    
    FxGripShaderValues* values  = [pluginCoder decodeObjectOfClass:[FxGripShaderValues class]
                                                            forKey:kFxGripShaderValuesCoderKey];
    [values setComponents:@[ @(inputRect.origin.x), @(inputRect.origin.y), @(inputRect.size.width), @(inputRect.size.height) ]
                   forKey:@"inputRect"];
    [values setComponents:@[ @(textRect.origin.x), @(textRect.origin.y), @(textRect.size.width), @(textRect.size.height) ]
                   forKey:@"textRect"];
    
    // The text is drawn in sRGB and the output is video gamma, so read its values as they are
    return [self.shaderPipeline renderDestinationImage:destinationImage
                                          sourceImages:(input != nil) ? @[ input ] : @[]
                                         keyedTextures:@{ @"text" : [textTexture newTextureViewWithPixelFormat:MTLPixelFormatRGBA8Unorm] }
                                                values:values
                                         hostPrimaries:kFxColorPrimaries_Rec709
                                             colorInfo:self.desiredProcessingColorInfo
                                                 error:outError];
}

@end
