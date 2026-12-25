//
//  FxTemporalBlur.m
//  PlugIn
//
//  Created by Apple on 4/27/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import <AVFoundation/AVFoundation.h>

#import "FxTemporalBlur.h"

enum {
    TB_TimeWidth    = 1
};

static NSString* const kFrameDuration = @"frameDuration";

@implementation FxTemporalBlur

// FxTemporalBlur.metal declares the Temporal Width parameter and blends the three frames
- (NSString *)shaderSource
{
    NSURL*  url = [[NSBundle bundleForClass:[FxTemporalBlur class]] URLForResource:@"FxTemporalBlur"
                                                                     withExtension:@"metal"];
    return [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:NULL];
}

- (BOOL)pluginCoder:(NSCoder *)coder
             atTime:(CMTime)renderTime
            quality:(FxQuality)qualityLevel
              error:(NSError * _Nullable *)error
{
    [coder encodeCMTime:self.frameDuration forKey:kFrameDuration];
    
    return [super pluginCoder:coder atTime:renderTime quality:qualityLevel error:error];
}

- (BOOL)scheduleInputs:(NSArray<FxImageTileRequest *> * _Nullable *)inputImageRequests
           pluginCoder:(NSCoder *)pluginCoder
                atTime:(CMTime)renderTime
                 error:(NSError * _Nullable *)error
{
    CMTime  offset  = CMTimeMultiply([pluginCoder decodeCMTimeForKey:kFrameDuration],
                                     [pluginCoder decodeIntAtIndex:TB_TimeWidth]);
    CMTime  frameTimes[3]   = { CMTimeAdd(renderTime, offset), renderTime, CMTimeSubtract(renderTime, offset) };
    
    NSMutableArray* results = [NSMutableArray arrayWithCapacity:3];
    for (int i = 0; i < 3; i++)
    {
        [results addObject:[[FxImageTileRequest alloc] initWithSource:kFxImageTileRequestSourceEffectClip
                                                                 time:frameTimes [ i ]
                                                       includeFilters:YES
                                                          parameterID:0]];
    }
    *inputImageRequests = results;
    
    return YES;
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
