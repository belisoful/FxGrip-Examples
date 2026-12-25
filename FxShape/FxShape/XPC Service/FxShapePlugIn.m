//
//  FxShapePlugIn.m
//  PlugIn
//
//  Created by Apple on 10/3/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxShapePlugIn.h"

@implementation FxShapePlugIn

- (id)initWithAPIManager:(id)apiManager
{
    self = [super initWithAPIManager:apiManager];

    if (self != nil)
    {
        self.mayRemapTime = NO;
    }

    return self;
}

// Look the parameter names up in Localizable.strings
- (BOOL)isInternationalized
{
    return YES;
}

// FxShapeShader.metal declares the parameters and draws the shapes
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[FxShapePlugIn class]] URLForResource:@"FxShapeShader"
                                                                    withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

// A point parameter's position within an image, in that image's space
static CGPoint ShapePoint(NSCoder *pluginCoder, uint64_t parameterID, CGRect image)
{
    const FxGripPoint*  point   = (const FxGripPoint *)[pluginCoder decodeBytesAtIndex:parameterID returnedLength:NULL];
    return CGPointMake(image.origin.x + point->x * image.size.width, image.origin.y + point->y * image.size.height);
}

- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
                sourceImages:(NSArray<FxImageTile *> *)sourceImages
            destinationImage:(FxImageTile *)destinationImage
                 pluginCoder:(NSCoder *)pluginCoder
                      atTime:(CMTime)renderTime
                       error:(NSError * _Nullable *)outError
{
    // Union the various objects
    CGRect  imageBounds = sourceImages [ 0 ].imageSpaceBounds;
    CGPoint lowerLeft   = ShapePoint(pluginCoder, kLowerLeftID, imageBounds);
    CGPoint upperRight  = ShapePoint(pluginCoder, kUpperRightID, imageBounds);
    CGPoint center      = ShapePoint(pluginCoder, kCircleCenter, imageBounds);
    double  radius      = [pluginCoder decodeDoubleAtIndex:kCircleRadius];
    CGRect  rectBounds  = CGRectMake(lowerLeft.x, lowerLeft.y, upperRight.x - lowerLeft.x, upperRight.y - lowerLeft.y);
    CGRect  circleBounds    = CGRectMake(center.x - radius, center.y - radius, radius * 2.0, radius * 2.0);
    
    imageBounds = CGRectUnion(CGRectUnion(imageBounds, rectBounds), circleBounds);
    *destinationImageRect = [destinationImage pixelBoundsForImageRect:imageBounds];
    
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
    *sourceTileRect = destinationTileRect;
    
    return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                  sourceImages:(NSArray<FxImageTile *> *)sourceImages
                   pluginCoder:(NSCoder *)pluginCoder
                        atTime:(CMTime)renderTime
                         error:(NSError * _Nullable *)outError
{
    // Hand the shader its points as output pixels
    FxGripShaderValues* values  = [pluginCoder decodeObjectOfClass:[FxGripShaderValues class]
                                                            forKey:kFxGripShaderValuesCoderKey];
    NSDictionary*   points  = @{ @"lowerLeft" : @(kLowerLeftID), @"upperRight" : @(kUpperRightID), @"circleCenter" : @(kCircleCenter) };
    for (NSString *key in points)
    {
        CGPoint point   = ShapePoint(pluginCoder, [points[key] intValue], sourceImages [ 0 ].imageSpaceBounds);
        point = [destinationImage pixelPointFromImagePoint:point];
        [values setComponents:@[ @(point.x), @(point.y) ] forKey:key];
    }
    
    return [self.shaderPipeline renderDestinationImage:destinationImage
                                          sourceImages:sourceImages
                                                values:values
                                         hostPrimaries:kFxColorPrimaries_Rec709
                                             colorInfo:self.desiredProcessingColorInfo
                                                 error:outError];
}

@end
