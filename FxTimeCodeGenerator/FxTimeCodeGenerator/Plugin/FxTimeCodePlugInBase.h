//
//  FxTimeCodePlugInBase.h
//  XPC Service
//
//  Created by Apple on 6/11/24.
//  Copyright © 2024 Apple Inc. All rights reserved.
//

#import <FxGrip/FxGrip.h>

NS_ASSUME_NONNULL_BEGIN

// The plug-in's timecode-related parameters
typedef enum TCParams {
    kTC_Font    = 1,
    kTC_Color   = 2,
    kTC_Size    = 3,
    kTC_Location    = 4,
    kTC_BackgroundColor = 5,
    kTC_FrameRate = 6,      // Used in both filters, but not generator
    kTC_ImageWell,          // Used in image well filter
    kTC_FirstShaderValue
} TCParams;

@interface FxTimeCodePlugInBase : FxGripShaderEffect

@property (readonly) BOOL hostIsMotion;

// Subclasses must override this method
- (NSString *)timeCodeAtTime:(CMTime)renderTime;

// The timecode at the rate the user chose in the frame rate menu
- (NSString *)timeCodeAtMenuRateForTime:(CMTime)renderTime
                              dropFrame:(BOOL)dropFrame;

// Where the timecode goes, in pixels
- (CGRect)textRectForImage:(FxImageTile *)image
               pluginCoder:(NSCoder *)pluginCoder;

// Draw the timecode over the input. The input covers inputRect, in pixels.
- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                         input:(nullable FxImageTile *)input
                     inputRect:(CGRect)inputRect
                      textRect:(CGRect)textRect
                   pluginCoder:(NSCoder *)pluginCoder
                         error:(NSError * _Nullable *)outError;

@end

NS_ASSUME_NONNULL_END
