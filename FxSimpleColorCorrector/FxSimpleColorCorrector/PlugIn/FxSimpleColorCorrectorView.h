//
//  FxSimpleColorCorrectorView.h
//  PlugIn
//
//  Created by Apple on 10/17/18.
//  Copyright © 2018-2023 Apple Inc. All rights reserved.
//

#import <FxGrip/FxGrip.h>

#define kColorWheelSize 200

// Parameter ID
enum {
    SCC_HueSaturation   = 1,
    SCC_Value,
    SCC_WindowButton,
    SCC_NextInstance,
    SCC_PreviousInstance,
    SCC_CloseWindow
};

// The type number for the Hue/Saturation parameter in FxSimpleColorCorrector.metal
enum {
    SCC_HueSaturationType   = 1000
};

// A custom parameter that holds an FxHueSaturation and shows the color wheel
@interface FxHueSaturationParameter : FxGripCustomParameter

@end

@interface FxSimpleColorCorrectorView : NSView <FxGripCustomViewDataDelegate>

- (instancetype)initWithFrame:(NSRect)frameRect
                 andParameter:(FxHueSaturationParameter *)parameter;

@end
