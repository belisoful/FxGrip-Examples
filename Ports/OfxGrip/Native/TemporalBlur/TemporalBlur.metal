#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 26 "GripKernel.slang"
struct GripTileMap_0
{
    float4 u_0;
    float4 v_0;
};


#line 39
struct GripTile_0
{
    float4 destinationBounds_0;
    float2 pixelScale_0;
    uint textureCount_0;
    uint reserved_0;
    array<GripTileMap_0, int(16)> textures_0;
    float4 imageBounds_0;
};


#line 23 "TemporalBlur.slang"
struct FramesValues_0
{
    float blend_0;
};


#line 33
struct KernelContext_0
{
    GripTile_0 constant* tile_0;
    texture2d<float, access::sample> source_0;
    sampler bilinear_0;
    texture2d<float, access::sample> before_0;
    texture2d<float, access::sample> after_0;
    FramesValues_0 constant* values_0;
    texture2d<float, access::read_write> destination_0;
};


#line 2839 "core.meta.slang"
uint2 gripTileSize_0(KernelContext_0 thread* kernelContext_0)
{

#line 53 "GripKernel.slang"
    return uint2(uint(kernelContext_0->tile_0->destinationBounds_0.z - kernelContext_0->tile_0->destinationBounds_0.x), uint(kernelContext_0->tile_0->destinationBounds_0.w - kernelContext_0->tile_0->destinationBounds_0.y));
}


#line 53
bool gripInsideTile_0(uint2 _S1, KernelContext_0 thread* kernelContext_1)
{

#line 53
    uint2 _S2 = gripTileSize_0(kernelContext_1);

#line 53
    bool _S3;

#line 61
    if((_S1.x) < (_S2.x))
    {

#line 61
        _S3 = (_S1.y) < (_S2.y);

#line 61
    }
    else
    {

#line 61
        _S3 = false;

#line 61
    }

#line 61
    return _S3;
}


#line 61
float2 gripImagePixel_0(uint2 _S4, KernelContext_0 thread* kernelContext_2)
{

#line 61
    float4 d_0 = kernelContext_2->tile_0->destinationBounds_0;

#line 70
    if(((kernelContext_2->tile_0->reserved_0) & 1U) != 0U)
    {
        return float2(d_0.x + float(_S4.x) + 0.5f, d_0.y + float(_S4.y) + 0.5f);
    }
    return float2(d_0.x + float(_S4.x) + 0.5f, d_0.w - float(_S4.y) - 0.5f);
}


#line 484 "core"
float2 gripTexCoord_0(uint _S5, float2 _S6, KernelContext_0 thread* kernelContext_3)
{

#line 184 "GripKernel.slang"
    if(_S5 >= 16U)
    {
        return float2(0.0f) ;
    }

    return float2(dot(kernelContext_3->tile_0->textures_0[_S5].u_0.xy, _S6) + kernelContext_3->tile_0->textures_0[_S5].u_0.z, dot(kernelContext_3->tile_0->textures_0[_S5].v_0.xy, _S6) + kernelContext_3->tile_0->textures_0[_S5].v_0.z);
}


#line 38 "TemporalBlur.slang"
[[kernel]] void blendFrames(uint3 tid_0 [[thread_position_in_grid]], GripTile_0 constant* tile_1 [[buffer(1)]], texture2d<float, access::sample> source_1 [[texture(0)]], sampler bilinear_1 [[sampler(0)]], texture2d<float, access::sample> before_1 [[texture(1)]], texture2d<float, access::sample> after_1 [[texture(2)]], FramesValues_0 constant* values_1 [[buffer(0)]], texture2d<float, access::read_write> destination_1 [[texture(3)]])
{

#line 38
    thread KernelContext_0 kernelContext_4;

#line 38
    (&kernelContext_4)->tile_0 = tile_1;

#line 38
    (&kernelContext_4)->source_0 = source_1;

#line 38
    (&kernelContext_4)->bilinear_0 = bilinear_1;

#line 38
    (&kernelContext_4)->before_0 = before_1;

#line 38
    (&kernelContext_4)->after_0 = after_1;

#line 38
    (&kernelContext_4)->values_0 = values_1;

#line 38
    (&kernelContext_4)->destination_0 = destination_1;

    uint2 _S7 = tid_0.xy;

#line 40
    bool _S8 = gripInsideTile_0(_S7, &kernelContext_4);

#line 40
    if(!_S8)
    {
        return;
    }

#line 42
    float2 _S9 = gripImagePixel_0(_S7, &kernelContext_4);

#line 42
    float2 _S10 = gripTexCoord_0(0U, _S9, &kernelContext_4);


    float4 now_0 = (((&kernelContext_4)->source_0).sample(((&kernelContext_4)->bilinear_0), (_S10), level((0.0f))));

#line 45
    float2 _S11 = gripTexCoord_0(1U, _S9, &kernelContext_4);
    float4 earlier_0 = (((&kernelContext_4)->before_0).sample(((&kernelContext_4)->bilinear_0), (_S11), level((0.0f))));

#line 46
    float2 _S12 = gripTexCoord_0(2U, _S9, &kernelContext_4);

#line 51
    (&kernelContext_4)->destination_0.write((earlier_0 * float4((1.0f - (&kernelContext_4)->values_0->blend_0))  * float4((&kernelContext_4)->values_0->blend_0)  + now_0 * float4((1.0f - (&kernelContext_4)->values_0->blend_0)) ) * float4((&kernelContext_4)->values_0->blend_0)  + (((&kernelContext_4)->after_0).sample(((&kernelContext_4)->bilinear_0), (_S12), level((0.0f)))) * float4((1.0f - (&kernelContext_4)->values_0->blend_0)) ,_S7);
    return;
}

