//
//  FxShapePlugIn.h
//  PlugIn
//
//  Created by Apple on 10/3/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <FxGrip/FxGrip.h>

// Parameter ID
enum {
    kLowerLeftID    = 1,
    kUpperRightID   = 2,
    kCircleCenter   = 3,
    kCircleRadius   = 4
};


@interface FxShapePlugIn : FxGripShaderEffect
@end
