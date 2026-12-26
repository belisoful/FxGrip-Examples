//
//  FxTemporalBlur.m
//  PlugIn
//
//  Created by Apple on 4/27/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxTemporalBlur.h"

@implementation FxTemporalBlur

// FxTemporalBlur.metal declares the Temporal Width parameter and the three frames, and blends them
- (NSString *)shaderResourceName
{
    return @"FxTemporalBlur";
}

- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
                sourceImages:(NSArray<FxImageTile *> *)sourceImages
            destinationImage:(FxImageTile *)destinationImage
                 pluginCoder:(NSCoder *)pluginCoder
                      atTime:(CMTime)renderTime
                       error:(NSError * _Nullable *)outError
{
    // The output covers all three frames
    CGRect  bounds  = CGRectNull;
    for (FxImageTile *image in sourceImages)
    {
        if (!CGRectIsEmpty(image.imageSpaceBounds))
        {
            bounds = CGRectUnion(bounds, image.imageSpaceBounds);
        }
    }
    *destinationImageRect = CGRectIsNull(bounds) ? kFxRect_Empty : [destinationImage pixelBoundsForImageRect:bounds];
    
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
    // The part of the output tile this frame covers
    FxImageTile*    image   = sourceImages [ sourceImageIndex ];
    CGRect          tile    = CGRectIntersection([destinationImage imageRectForPixelBounds:destinationTileRect],
                                                 image.imageSpaceBounds);
    *sourceTileRect = CGRectIsEmpty(tile) ? kFxRect_Empty : [image pixelBoundsForImageRect:tile];
    
    return YES;
}

@end
