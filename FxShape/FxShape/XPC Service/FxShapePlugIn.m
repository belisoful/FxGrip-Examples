//
//  FxShapePlugIn.m
//  PlugIn
//
//  Created by Apple on 10/3/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxShapePlugIn.h"

@implementation FxShapePlugIn

- (id)initWithAPIManager:(id)apiManager
{
    self = [super initWithAPIManager:apiManager];

    if (self != nil)
    {
        self.mayRemapTime = NO;
    }

    return self;
}

// Look the parameter names up in Localizable.strings
- (BOOL)isInternationalized
{
    return YES;
}

// FxShapeShader.metal declares the parameters and draws the shapes
- (NSString *)shaderResourceName
{
    return @"FxShapeShader";
}

@end
