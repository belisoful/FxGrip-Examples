//
//  FxTimeCodeFilterPlugIn.m
//  Wrapper Application
//
//  Created by Apple on 6/11/24.
//  Copyright © 2024 Apple Inc. All rights reserved.
//

#import "FxTimeCodeFilterPlugIn.h"

@implementation FxTimeCodeFilterPlugIn

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
    // In FCP, the -[FxTimingAPI_v4 frameDuration] field returns the duration
    // of the thing the effect is applied to, which is what we want.
    // Unfortunately, in Motion, it always returns the project's frame duration.
    // So in Motion we'll show a menu where the user can tell us the frame
    // rate of the footage. Inelegant, but it works. When building a
    // Final Cut Effect template in Motion, we would skip publishing
    // this parameter since it's not needed.
    NSMutableArray* parameters  = [super parametersConfiguration];
    [parameters addObject:@{ @"id" : @(kTC_FrameRate),
                             @"type" : @"menu",
                             @"name" : @"Footage Frame Rate",
                             @"items" : [FxGripTimecode frameRateMenuEntries],
                             @"default" : @(FxGripFrameRate_29_97) }];
    return parameters;
}

- (NSString *)timeCodeAtTime:(CMTime)renderTime
{
    // Motion always returns timeline frame duration for -frameDurationCall,
    // so if we're in Motion, check what the user selected for
    // frame rate.
    return self.hostIsMotion ? [self timeCodeAtMenuRateForTime:renderTime dropFrame:NO]
                             : [self inputTimecodeStringForTime:renderTime];
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                  sourceImages:(NSArray<FxImageTile *> *)sourceImages
                   pluginCoder:(NSCoder *)pluginCoder
                        atTime:(CMTime)renderTime
                         error:(NSError * _Nullable *)outError
{
    return [self renderDestinationImage:destinationImage
                                  input:sourceImages[0]
                              inputRect:FxGripRectToCGRect(sourceImages[0].tilePixelBounds)
                               textRect:[self textRectForImage:destinationImage pluginCoder:pluginCoder]
                            pluginCoder:pluginCoder
                                  error:outError];
}

@end
