//
//  FxTimeCodeImageWellPlugIn.m
//  XPC Service
//
//  Created by Apple on 6/12/24.
//  Copyright © 2024 Apple Inc. All rights reserved.
//

#import "FxTimeCodeImageWellPlugIn.h"

@implementation FxTimeCodeImageWellPlugIn

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
    NSMutableArray* parameters  = [super parametersConfiguration];
    [parameters addObject:@{ @"id" : @(kTC_ImageWell),
                             @"type" : @"imageref",
                             @"name" : @"Image Well" }];
    [parameters addObject:@{ @"id" : @(kTC_FrameRate),
                             @"type" : @"menu",
                             @"name" : @"Image Well Frame Rate",
                             @"items" : [FxGripTimecode frameRateMenuEntries],
                             @"default" : @(FxGripFrameRate_29_97) }];
    return parameters;
}

- (NSString *)timeCodeAtTime:(CMTime)renderTime
{
    // Motion only returns whether the project is in drop frame or not, not
    // whether an image well input is in drop frame format or not.
    return [self timeCodeAtMenuRateForTime:renderTime
                                 dropFrame:[self isDropFrameOfImageParameter:kTC_ImageWell]];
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
    *sourceTileRect = (sourceImageIndex == 0) ? destinationTileRect : sourceImages[1].imagePixelBounds;
    return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                  sourceImages:(NSArray<FxImageTile *> *)sourceImages
                   pluginCoder:(NSCoder *)pluginCoder
                        atTime:(CMTime)renderTime
                         error:(NSError * _Nullable *)outError
{
    FxImageTile*    input       = sourceImages[0];
    CGRect          inputRect   = FxGripRectToCGRect(input.tilePixelBounds);
    if ((sourceImages.count == 2) && (sourceImages[1].ioSurface != nil))
    {
        // Stretch or compress the image well image if it's not the same size as the
        // image the filter is applied to.
        input = sourceImages[1];
        inputRect = FxGripRectToCGRect(sourceImages[0].imagePixelBounds);
        if (input.imageOrigin == kFxImageOrigin_TOP_LEFT)
        {
            inputRect.origin.y += inputRect.size.height;
            inputRect.size.height *= -1.0;
        }
    }
    
    return [self renderDestinationImage:destinationImage
                                  input:input
                              inputRect:inputRect
                               textRect:[self textRectForImage:destinationImage pluginCoder:pluginCoder]
                            pluginCoder:pluginCoder
                                  error:outError];
}

@end
