//
//  FxTimeCodeGeneratorPlugIn.m
//  FxTimeCodeGenerator
//
//  Created by Apple on 5/29/24.
//  Copyright © 2024 Apple Inc. All rights reserved.
//

#import "FxTimeCodeGeneratorPlugIn.h"

@implementation FxTimeCodeGeneratorPlugIn

- (NSString *)timeCodeAtTime:(CMTime)renderTime
{
    CMTime displayTime = renderTime;
    if (!self.hostIsMotion)
    {
        [self timelineTime:&displayTime
             fromInputTime:renderTime];
    }
    
    return [FxGripTimecode stringForTime:displayTime
                           frameDuration:self.timelineFrameDuration
                               dropFrame:self.isTimelineDropFrame];
}

- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
                sourceImages:(NSArray<FxImageTile *> *)sourceImages
            destinationImage:(FxImageTile *)destinationImage
                 pluginCoder:(NSCoder *)pluginCoder
                      atTime:(CMTime)renderTime
                       error:(NSError * _Nullable *)outError
{
    CGRect  textRect    = [self textRectForImage:destinationImage pluginCoder:pluginCoder];
    destinationImageRect->left = textRect.origin.x;
    destinationImageRect->right = destinationImageRect->left + textRect.size.width;
    destinationImageRect->bottom = textRect.origin.y;
    destinationImageRect->top = destinationImageRect->bottom + textRect.size.height;
    
    return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                  sourceImages:(NSArray<FxImageTile *> *)sourceImages
                   pluginCoder:(NSCoder *)pluginCoder
                        atTime:(CMTime)renderTime
                         error:(NSError * _Nullable *)outError
{
    return [self renderDestinationImage:destinationImage
                                  input:nil
                              inputRect:CGRectZero
                               textRect:[self textRectForImage:destinationImage pluginCoder:pluginCoder]
                            pluginCoder:pluginCoder
                                  error:outError];
}

@end
