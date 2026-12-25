//
//  FxPictureInPicture.m
//  PlugIn
//
//  Created by Apple on 1/24/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxPictureInPicture.h"


// Parameter IDs
enum {
    kPIP_Image  = 1,
    kPIP_Location,
    kPIP_Scale
};

// Image IDs
enum {
    kImg_Source = 0,
    kImg_Overlay = 1
};

@implementation FxPictureInPicture

- (id)initWithAPIManager:(id)newApiManager
{
    self = [super initWithAPIManager:newApiManager];
    
    if (self != nil)
    {
        self.mayRemapTime = NO;
    }
    
    return self;
}

// FxPictureInPicture.metal declares the parameters and composites the overlay
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[FxPictureInPicture class]] URLForResource:@"FxPictureInPicture"
                                                                         withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

// Where the scaled overlay goes, in image space
- (CGRect)overlayRectForSourceImages:(NSArray<FxImageTile *> *)sourceImages
                         pluginCoder:(NSCoder *)pluginCoder
{
    const FxGripPoint*  location    = (const FxGripPoint *)[pluginCoder decodeBytesAtIndex:kPIP_Location returnedLength:NULL];
    double              scale       = [pluginCoder decodeDoubleAtIndex:kPIP_Scale];
    CGRect              source      = sourceImages [ kImg_Source ].imageSpaceBounds;
    CGRect              overlay     = sourceImages [ kImg_Overlay ].imageSpaceBounds;
    CGFloat             width       = overlay.size.width * scale;
    CGFloat             height      = overlay.size.height * scale;
    
    return CGRectMake(source.origin.x + location->x * source.size.width - width / 2.0,
                      source.origin.y + location->y * source.size.height - height / 2.0,
                      width, height);
}

- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
                sourceImages:(NSArray<FxImageTile *> *)sourceImages
            destinationImage:(FxImageTile *)destinationImage
                 pluginCoder:(NSCoder *)pluginCoder
                      atTime:(CMTime)renderTime
                       error:(NSError * _Nullable *)outError
{
    CGRect  overlay = [self overlayRectForSourceImages:sourceImages pluginCoder:pluginCoder];
    *destinationImageRect = [destinationImage pixelBoundsForImageRect:CGRectUnion(sourceImages [ kImg_Source ].imageSpaceBounds, overlay)];
    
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
    if (sourceImageIndex == kImg_Source)
    {
        *sourceTileRect = destinationTileRect;
        return YES;
    }
    
    // Intersect the output tile with the scaled overlay
    CGRect  overlay = [self overlayRectForSourceImages:sourceImages pluginCoder:pluginCoder];
    CGRect  tile    = CGRectIntersection(overlay, [destinationImage imageRectForPixelBounds:destinationTileRect]);
    if (CGRectIsEmpty(tile))
    {
        *sourceTileRect = kFxRect_Empty;
        return YES;
    }
    
    // Remove the offset and the scale
    double  scale   = [pluginCoder decodeDoubleAtIndex:kPIP_Scale];
    CGRect  image   = sourceImages [ kImg_Overlay ].imageSpaceBounds;
    tile = CGRectMake(CGRectGetMidX(image) + (tile.origin.x - CGRectGetMidX(overlay)) / scale,
                      CGRectGetMidY(image) + (tile.origin.y - CGRectGetMidY(overlay)) / scale,
                      tile.size.width / scale, tile.size.height / scale);
    *sourceTileRect = [sourceImages [ kImg_Overlay ] pixelBoundsForImageRect:tile];
    
    return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                  sourceImages:(NSArray<FxImageTile *> *)sourceImages
                   pluginCoder:(NSCoder *)pluginCoder
                        atTime:(CMTime)renderTime
                         error:(NSError * _Nullable *)outError
{
    // Give the shader the location as the output pixel where the overlay's own origin lands
    double  scale   = [pluginCoder decodeDoubleAtIndex:kPIP_Scale];
    CGRect  overlay = [self overlayRectForSourceImages:sourceImages pluginCoder:pluginCoder];
    CGRect  image   = sourceImages [ kImg_Overlay ].imageSpaceBounds;
    CGPoint center  = [destinationImage pixelPointFromImagePoint:CGPointMake(CGRectGetMidX(overlay), CGRectGetMidY(overlay))];
    CGPoint origin  = [destinationImage pixelPointFromImagePoint:CGPointMake(CGRectGetMidX(image), CGRectGetMidY(image))];
    
    FxGripShaderValues* values  = [FxGripShaderValues new];
    [values setDouble:scale forKey:@"scale"];
    [values setComponents:@[ @(center.x - origin.x * scale), @(center.y - origin.y * scale) ] forKey:@"location"];
    
    return [self.shaderPipeline renderDestinationImage:destinationImage
                                          sourceImages:sourceImages
                                                values:values
                                         hostPrimaries:kFxColorPrimaries_Rec709
                                             colorInfo:self.desiredProcessingColorInfo
                                                 error:outError];
}

@end
