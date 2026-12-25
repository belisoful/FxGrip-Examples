//
//  FxHueSaturation.h
//  PlugIn
//
//  Created by Apple on 10/22/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import <FxGrip/FxGrip.h>

@interface FxHueSaturation : NSObject <NSSecureCoding, NSCopying, FxCustomParameterInterpolation_v2>

@property double    hue;        // An angle in radians between 0 and 2Pi
@property double    saturation; // A value between 0 and 1

- (instancetype)initWithHue:(double)hue
                 saturation:(double)sat;

@end
