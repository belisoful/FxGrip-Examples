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

@end
