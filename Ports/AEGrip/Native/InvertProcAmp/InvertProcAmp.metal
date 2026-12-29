#include <metal_stdlib>
#include <metal_math>
#include <metal_texture>
using namespace metal;

#line 113 "GripKernel.slang"
float4 gripStraight_0(float4 color_0)
{
    float _S1 = color_0.w;

#line 115
    float4 _S2;

#line 115
    if(_S1 > 0.0f)
    {

#line 115
        _S2 = float4(color_0.xyz / float3(_S1) , _S1);

#line 115
    }
    else
    {

#line 115
        _S2 = float4(0.0f) ;

#line 115
    }

#line 115
    return _S2;
}


float4 gripPremultiplied_0(float4 color_1)
{
    float _S3 = color_1.w;

#line 121
    return float4(color_1.xyz * float3(_S3) , _S3);
}


#line 26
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


#line 17 "InvertProcAmp.slang"
struct ProcAmpValues_0
{
    float brightness_0;
    float contrast_0;
    float hue_0;
    float saturation_0;
};



struct KernelContext_0
{
    GripTile_0 constant* tile_0;
    texture2d<float, access::sample> source_0;
    sampler bilinear_0;
    ProcAmpValues_0 constant* values_0;
    texture2d<float, access::read_write> destination_0;
};


#line 2839 "core.meta.slang"
uint2 gripTileSize_0(KernelContext_0 thread* kernelContext_0)
{

#line 53 "GripKernel.slang"
    return uint2(uint(kernelContext_0->tile_0->destinationBounds_0.z - kernelContext_0->tile_0->destinationBounds_0.x), uint(kernelContext_0->tile_0->destinationBounds_0.w - kernelContext_0->tile_0->destinationBounds_0.y));
}


#line 53
bool gripInsideTile_0(uint2 _S4, KernelContext_0 thread* kernelContext_1)
{

#line 53
    uint2 _S5 = gripTileSize_0(kernelContext_1);

#line 53
    bool _S6;

#line 61
    if((_S4.x) < (_S5.x))
    {

#line 61
        _S6 = (_S4.y) < (_S5.y);

#line 61
    }
    else
    {

#line 61
        _S6 = false;

#line 61
    }

#line 61
    return _S6;
}


#line 61
float2 gripImagePixel_0(uint2 _S7, KernelContext_0 thread* kernelContext_2)
{

#line 61
    float4 d_0 = kernelContext_2->tile_0->destinationBounds_0;

#line 70
    if(((kernelContext_2->tile_0->reserved_0) & 1U) != 0U)
    {
        return float2(d_0.x + float(_S7.x) + 0.5f, d_0.y + float(_S7.y) + 0.5f);
    }
    return float2(d_0.x + float(_S7.x) + 0.5f, d_0.w - float(_S7.y) - 0.5f);
}


#line 74
float2 gripTexCoord_0(uint _S8, float2 _S9, KernelContext_0 thread* kernelContext_3)
{

#line 184
    if(_S8 >= 16U)
    {
        return float2(0.0f) ;
    }

    return float2(dot(kernelContext_3->tile_0->textures_0[_S8].u_0.xy, _S9) + kernelContext_3->tile_0->textures_0[_S8].u_0.z, dot(kernelContext_3->tile_0->textures_0[_S8].v_0.xy, _S9) + kernelContext_3->tile_0->textures_0[_S8].v_0.z);
}


#line 32 "InvertProcAmp.slang"
[[kernel]] void fxGripKernel(uint3 tid_0 [[thread_position_in_grid]], GripTile_0 constant* tile_1 [[buffer(1)]], texture2d<float, access::sample> source_1 [[texture(0)]], sampler bilinear_1 [[sampler(0)]], ProcAmpValues_0 constant* values_1 [[buffer(0)]], texture2d<float, access::read_write> destination_1 [[texture(1)]])
{

#line 32
    thread KernelContext_0 kernelContext_4;

#line 32
    (&kernelContext_4)->tile_0 = tile_1;

#line 32
    (&kernelContext_4)->source_0 = source_1;

#line 32
    (&kernelContext_4)->bilinear_0 = bilinear_1;

#line 32
    (&kernelContext_4)->values_0 = values_1;

#line 32
    (&kernelContext_4)->destination_0 = destination_1;

    uint2 _S10 = tid_0.xy;

#line 34
    bool _S11 = gripInsideTile_0(_S10, &kernelContext_4);

#line 34
    if(!_S11)
    {

#line 35
        return;
    }

#line 35
    float2 _S12 = gripImagePixel_0(_S10, &kernelContext_4);

#line 35
    float2 _S13 = gripTexCoord_0(0U, _S12, &kernelContext_4);

    float4 color_2 = (((&kernelContext_4)->source_0).sample(((&kernelContext_4)->bilinear_0), (_S13), level((0.0f))));
    float3 rgb_0 = float3(1.0f)  - saturate(gripStraight_0(color_2).xyz);

    float luma_0 = dot(rgb_0, float3(0.29899999499320984f, 0.58700001239776611f, 0.11400000005960464f));
    float u_1 = (rgb_0.z - luma_0) / 1.77199995517730713f;
    float v_1 = (rgb_0.x - luma_0) / 1.40199995040893555f;
    float luma_1 = (luma_0 * (&kernelContext_4)->values_0->contrast_0 + (&kernelContext_4)->values_0->brightness_0) / 100.0f;
    float2 turn_0 = float2(cos((&kernelContext_4)->values_0->hue_0), sin((&kernelContext_4)->values_0->hue_0)) * float2((&kernelContext_4)->values_0->saturation_0)  / float2(100.0f) ;
    float _S14 = turn_0.x;

#line 45
    float _S15 = turn_0.y;

#line 45
    float _S16 = u_1 * _S14 - v_1 * _S15;

#line 45
    float _S17 = v_1 * _S14 + u_1 * _S15;

    (&kernelContext_4)->destination_0.write(gripPremultiplied_0(float4(float3(luma_1 + 1.40199995040893555f * _S17, luma_1 - 0.34413599967956543f * _S16 - 0.71413600444793701f * _S17, luma_1 + 1.77199995517730713f * _S16), color_2.w)),_S10);
    return;
}

