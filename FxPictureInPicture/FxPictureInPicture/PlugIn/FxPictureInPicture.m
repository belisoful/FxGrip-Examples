//
//  FxPictureInPicture.m
//  PlugIn
//
//  Created by Apple on 1/24/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxPictureInPicture.h"


@implementation FxPictureInPicture

- (id)initWithAPIManager:(id)newApiManager
{
    self = [super initWithAPIManager:newApiManager];
    
    if (self != nil)
    {
        self.mayRemapTime = NO;
    }
    
    return self;
}

// FxPictureInPicture.metal declares the parameters, places the overlay, and composites it
- (NSString *)shaderResourceName
{
    return @"FxPictureInPicture";
}

@end
