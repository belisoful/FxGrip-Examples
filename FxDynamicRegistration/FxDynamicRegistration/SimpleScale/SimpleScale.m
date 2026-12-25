//
//  SimpleScale.m
//  PlugIn
//
//  Created by Apple on 2/19/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.

#import "SimpleScale.h"

enum {
    SS_Scale = 1
};

// Draws the source tile stretched over the output tile
static NSString* const kSimpleScaleShader = @""
    "/* FxGripShader { parameters: ["
    "    { id: 1, type: 'float', name: 'Scale', key: 'scale', default: 1.5,"
    "      minimum: 0.001, maximum: 100.0, slidermin: 0.001, slidermax: 10.0, delta: 0.1 },"
    "] } */\n"
    "fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],"
    "                                     texture2d<float> colorTexture [[texture(0)]],"
    "                                     constant FxGripShaderTile &tile [[buffer(1)]])"
    "{"
    "    constexpr sampler textureSampler(filter::linear);"
    "    float2 outputSize = tile.destinationBounds.zw - tile.destinationBounds.xy;"
    "    return colorTexture.sample(textureSampler, in.position.xy / outputSize);"
    "}";

@implementation SimpleScale

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
    return @{
        @"className" : @"SimpleScale",
        @"displayName" : @"Simple Scale",
        @"group" : @"29CB3EBF-60C2-4634-B29C-11C6FE8C9E9E",
        @"groupName" : @"Examples",
        @"infoString" : @"Does simple scaling",
        @"protocolNames" : @[ @"FxFilter" ],
        @"uuid" : @"D0B6D81D-6767-40F5-8CA5-5105FD1B1BD3",
        @"version" : @"1",
    };
}

- (nullable instancetype)initWithAPIManager:(id<PROAPIAccessing>)newApiManager
{
    self = [super initWithAPIManager:newApiManager];
    
    if (self != nil)
    {
        self.mayRemapTime = NO;
    }
    
    return self;
}

- (NSString *)shaderSource
{
    return kSimpleScaleShader;
}

// Scales a rectangle about the center of another one
static CGRect ScaleRect(CGRect rect, CGRect image, double scale)
{
    CGFloat x   = (rect.origin.x - CGRectGetMidX(image)) * scale;
    CGFloat y   = (rect.origin.y - CGRectGetMidY(image)) * scale;
    return CGRectMake(CGRectGetMidX(image) + x, CGRectGetMidY(image) + y, rect.size.width * scale, rect.size.height * scale);
}

- (BOOL)sourceTileRect:(FxRect *)sourceTileRect
      sourceImageIndex:(NSUInteger)sourceImageIndex
          sourceImages:(NSArray<FxImageTile *> *)sourceImages
   destinationTileRect:(FxRect)destinationTileRect
      destinationImage:(FxImageTile *)destinationImage
           pluginCoder:(NSCoder *)pluginCoder
                atTime:(CMTime)renderTime
                 error:(NSError * _Nullable *)outError
{
    double  scale   = [pluginCoder decodeDoubleAtIndex:SS_Scale];
    CGRect  tile    = [destinationImage imageRectForPixelBounds:destinationTileRect];
    *sourceTileRect = [sourceImages [ 0 ] pixelBoundsForImageRect:ScaleRect(tile, destinationImage.imageSpaceBounds, 1.0 / scale)];
    
    return YES;
}

- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
                sourceImages:(NSArray<FxImageTile *> *)sourceImages
            destinationImage:(FxImageTile *)destinationImage
                 pluginCoder:(NSCoder *)pluginCoder
                      atTime:(CMTime)renderTime
                       error:(NSError * _Nullable *)outError
{
    if (sourceImages.count < 1)
    {
        return NO;
    }
    
    double  scale   = [pluginCoder decodeDoubleAtIndex:SS_Scale];
    CGRect  image   = sourceImages [ 0 ].imageSpaceBounds;
    *destinationImageRect = [destinationImage pixelBoundsForImageRect:ScaleRect(image, image, scale)];
    
    return YES;
}

@end
