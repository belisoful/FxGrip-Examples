//
//  FxShapeOSC.m
//  PlugIn
//
//  Created by Apple on 10/3/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxShapeOSC.h"
#import "FxShapePlugIn.h"

enum {
    kFSPart_Rectangle   = 1,
    kFSPart_Circle = 2,
};

@implementation FxShapeOSC

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)newAPIManager
{
    self = [super initWithAPIManager:newAPIManager];
    
    if (self != nil)
    {
        // The last part added is the first one the mouse hits
        [self addPart:[FxGripOSCCirclePart partWithID:kFSPart_Circle
                                    centerParameterID:kCircleCenter
                                    radiusParameterID:kCircleRadius]];
        [self addPart:[FxGripOSCRectPart partWithID:kFSPart_Rectangle
                               lowerLeftParameterID:kLowerLeftID
                              upperRightParameterID:kUpperRightID]];
    }
    
    return self;
}

@end
