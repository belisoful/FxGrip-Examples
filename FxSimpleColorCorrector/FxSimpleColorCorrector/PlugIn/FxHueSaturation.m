//
//  FxHueSaturation.m
//  PlugIn
//
//  Created by Apple on 10/22/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

#import "FxHueSaturation.h"

static NSString*    kKey_Hue        = @"Hue";
static NSString*    kKey_Saturation = @"Saturation";

@implementation FxHueSaturation

- (instancetype)initWithHue:(double)hue
                 saturation:(double)sat
{
    self = [super init];
    
    if (self != nil)
    {
        self.hue = hue;
        self.saturation = sat;
    }
    
    return self;
}

+ (BOOL)supportsSecureCoding
{
    return YES;
}

- (instancetype)initWithCoder:(NSCoder *)aDecoder
{
    self = [super init];
    
    if (self != nil)
    {
        _hue = [aDecoder decodeDoubleForKey:kKey_Hue];
        _saturation = [aDecoder decodeDoubleForKey:kKey_Saturation];
    }
    
    return self;
}

- (void)encodeWithCoder:(NSCoder *)aCoder
{
    [aCoder encodeDouble:_hue
                  forKey:kKey_Hue];
    [aCoder encodeDouble:_saturation
                  forKey:kKey_Saturation];
}

- (instancetype)copyWithZone:(NSZone *)zone
{
    FxHueSaturation*    newInstance = [[FxHueSaturation alloc] initWithHue:self.hue
                                                                saturation:self.saturation];
    
    return newInstance;
}

- (NSObject<NSSecureCoding, NSCopying>*)interpolateBetween:(NSObject<NSSecureCoding, NSCopying>*)rightValue
                                                withWeight:(float)weight
{
    FxHueSaturation*    rhs = (FxHueSaturation*)rightValue;
    double              newHue  = fmod(self.hue + (rhs.hue - self.hue) * weight, M_PI * 2.0);
    double              newSat  = self.saturation + (rhs.saturation - self.saturation) * weight;
    FxHueSaturation*    result  = [[FxHueSaturation alloc] initWithHue:newHue
                                                            saturation:newSat];
    return result;
}

- (BOOL)isEqual:(NSObject<NSSecureCoding, NSCopying>*)object
{
    FxHueSaturation*    rhs = (FxHueSaturation*)object;
    if ((self.hue == rhs.hue) && (self.saturation == rhs.saturation))
    {
        return YES;
    }
    
    return NO;
}

@end
