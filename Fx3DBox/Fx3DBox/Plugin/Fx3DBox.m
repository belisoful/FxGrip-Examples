//
//  Fx3DBox.m
//  Fx3DBox
//
//  Created by Apple on 1/7/20.
//  Copyright © 2020-2023 Apple, Inc. All rights reserved.
//

#import "Fx3DBox.h"
#import "TileableRemoteBrightnessShaderTypes.h"
#import "BoxVertices.h"

// The host's matrices are in row order, and Metal's are in column order
static simd_float4x4 MetalMatrix(Matrix44Data *doubleMatrix)
{
    simd_float4x4 floatMatrix;
    [NSCoder floatMatrix:&floatMatrix fromDoubleMatrix:doubleMatrix];
    return simd_transpose(floatMatrix);
}

@implementation Fx3DBox

- (nullable instancetype)initWithAPIManager:(id<PROAPIAccessing>)newApiManager;
{
    self = [super initWithAPIManager:newApiManager];
    if (self != nil)
    {
        self.mayRemapTime = NO;
        self.drawsInScreenSpace = YES;
    }
    return self;
}

//---------------------------------------------------------
// pluginCoder:atTime:quality:error
//
// Stores the layer, view, and projection matrices for the render.
//---------------------------------------------------------

- (BOOL)pluginCoder:(NSCoder *)coder
             atTime:(CMTime)renderTime
            quality:(FxQuality)qualityLevel
              error:(NSError * _Nullable *)error
{
    id<Fx3DAPI_v5>  threeDAPI   = self.apiManager.spaceAPIv5;
    if (threeDAPI == nil)
    {
        if (error != NULL)
        {
            *error = [NSError errorWithDomain:FxPlugErrorDomain
                                         code:kFxError_APIUnavailable
                                     userInfo:@{ NSLocalizedDescriptionKey : @"Unable to retrieve Fx3DAPI_v5" }];
        }
        return NO;
    }
    [coder encodeFx3DAPI:threeDAPI];
    
    return YES;
}

//---------------------------------------------------------
// renderDestinationImage:sourceImages:pluginCoder:atTime:error:
//
// The host will call this method when it wants your plug-in to render an image
// tile of the output image. Note that this method will be called on multiple
// threads at the same time.
//---------------------------------------------------------

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
                  sourceImages:(NSArray<FxImageTile *> *)sourceImages
                   pluginCoder:(NSCoder *)pluginCoder
                        atTime:(CMTime)renderTime
                         error:(NSError * _Nullable *)outError
{
    simd_float4x4 modelMatrix         = MetalMatrix([pluginCoder decodeFx3DModelMatrixData]);
    simd_float4x4 viewMatrix          = MetalMatrix([pluginCoder decodeFx3DViewMatrixData]);
    simd_float4x4 projectionMatrix    = MetalMatrix([pluginCoder decodeFx3DProjectionMatrixData]);
    
    // The queue goes back to the cache when it leaves scope
    FxGripMTLCommandQueue*      commandQueue    = [FxGripMTLDeviceCache scopedCommandQueueForImageTile:destinationImage];
    FxGripMTLDeviceCacheItem*   deviceItem      = commandQueue.deviceCacheItem;
    id<MTLCommandBuffer>        commandBuffer   = [commandQueue commandBuffer];
    commandBuffer.label = @"Fx3DBox Command Buffer";
    
    MTLRenderPassDescriptor*    renderPassDescriptor    = [MTLRenderPassDescriptor renderPassDescriptor];
    renderPassDescriptor.colorAttachments [ 0 ].texture = destinationImage.metalTexture;
    renderPassDescriptor.colorAttachments [ 0 ].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
    renderPassDescriptor.colorAttachments [ 0 ].loadAction = MTLLoadActionClear;
    renderPassDescriptor.depthAttachment.texture = [FxGripMTLDeviceCache depthTexture:destinationImage.tilePixelBounds
                                                                            forDevice:deviceItem.gpuDevice];
    renderPassDescriptor.depthAttachment.loadAction = MTLLoadActionClear;
    
    id<MTLRenderCommandEncoder>   commandEncoder  = [commandBuffer renderCommandEncoderWithDescriptor:renderPassDescriptor];
    [commandEncoder setCullMode:MTLCullModeBack];
    [commandEncoder setFrontFacingWinding:MTLWindingClockwise];
    [commandEncoder setRenderPipelineState:[deviceItem pipelineStateWithVertexShader:@"vertexShader"
                                                                      fragmentShader:@"fragmentShader"]];
    [commandEncoder setDepthStencilState:deviceItem.depthState];
    [commandEncoder setVertexBytes:vertices length:sizeof(vertices) atIndex:BVI_Vertices];
    [commandEncoder setVertexBytes:&modelMatrix length:sizeof(modelMatrix) atIndex:BVI_ModelMatrix];
    [commandEncoder setVertexBytes:&viewMatrix length:sizeof(viewMatrix) atIndex:BVI_ViewMatrix];
    [commandEncoder setVertexBytes:&projectionMatrix length:sizeof(projectionMatrix) atIndex:BVI_ProjectionMatrix];
    [commandEncoder drawPrimitives:MTLPrimitiveTypeTriangle
                       vertexStart:0
                       vertexCount:sizeof(vertices) / (sizeof(vertices[0]))];
    [commandEncoder endEncoding];
    
    [commandBuffer commit];
    [commandBuffer waitUntilCompleted];
    
    return YES;
}

@end
