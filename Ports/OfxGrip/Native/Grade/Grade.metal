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


#line 19 "Grade.slang"
struct GradeValues_0
{
    array<float4, int(10)> levels_0;
};


#line 5423 "hlsl.meta.slang"
struct KernelContext_0
{
    GripTile_0 constant* tile_0;
    texture2d<float, access::sample> source_0;
    sampler bilinear_0;
    GradeValues_0 constant* values_0;
    texture2d<float, access::sample> curves_0;
    texture2d<float, access::read_write> destination_0;
};


#line 33 "Grade.slang"
float curve_0(int row_0, float x_0, KernelContext_0 thread* kernelContext_0)
{


    return ((kernelContext_0->curves_0).sample((kernelContext_0->bilinear_0), (float2((saturate(x_0) * 1023.0f + 0.5f) / 1024.0f, (float(row_0) + 0.5f) / 4.0f)), level((0.0f)))).x;
}


#line 2839 "core.meta.slang"
uint2 gripTileSize_0(KernelContext_0 thread* kernelContext_1)
{

#line 53 "GripKernel.slang"
    return uint2(uint(kernelContext_1->tile_0->destinationBounds_0.z - kernelContext_1->tile_0->destinationBounds_0.x), uint(kernelContext_1->tile_0->destinationBounds_0.w - kernelContext_1->tile_0->destinationBounds_0.y));
}


#line 53
bool gripInsideTile_0(uint2 _S1, KernelContext_0 thread* kernelContext_2)
{

#line 53
    uint2 _S2 = gripTileSize_0(kernelContext_2);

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
float2 gripImagePixel_0(uint2 _S4, KernelContext_0 thread* kernelContext_3)
{

#line 61
    float4 d_0 = kernelContext_3->tile_0->destinationBounds_0;

#line 70
    if(((kernelContext_3->tile_0->reserved_0) & 1U) != 0U)
    {
        return float2(d_0.x + float(_S4.x) + 0.5f, d_0.y + float(_S4.y) + 0.5f);
    }
    return float2(d_0.x + float(_S4.x) + 0.5f, d_0.w - float(_S4.y) - 0.5f);
}


#line 74
float2 gripTexCoord_0(uint _S5, float2 _S6, KernelContext_0 thread* kernelContext_4)
{

#line 184
    if(_S5 >= 16U)
    {
        return float2(0.0f) ;
    }

    return float2(dot(kernelContext_4->tile_0->textures_0[_S5].u_0.xy, _S6) + kernelContext_4->tile_0->textures_0[_S5].u_0.z, dot(kernelContext_4->tile_0->textures_0[_S5].v_0.xy, _S6) + kernelContext_4->tile_0->textures_0[_S5].v_0.z);
}


#line 189
float4 gripLevels_0(float4 _S7, KernelContext_0 thread* kernelContext_5)
{

#line 189
    float4 _S8 = _S7;

#line 189
    int stage_0 = int(0);

#line 171
    for(;;)
    {

#line 171
        if(stage_0 < int(2))
        {
        }
        else
        {

#line 171
            break;
        }
        int l_0 = stage_0 * int(5);
        float4 _S9 = float4(0.00009999999747379f) ;
        float4 _S10 = mix(kernelContext_5->values_0->levels_0[l_0 + int(1)], kernelContext_5->values_0->levels_0[l_0 + int(3)], pow(saturate((_S8 - kernelContext_5->values_0->levels_0[l_0]) / max(kernelContext_5->values_0->levels_0[l_0 + int(2)] - kernelContext_5->values_0->levels_0[l_0], _S9)), float4(1.0f)  / max(kernelContext_5->values_0->levels_0[l_0 + int(4)], _S9)));

#line 171
        int _S11 = stage_0 + int(1);

#line 171
        _S8 = _S10;

#line 171
        stage_0 = _S11;

#line 171
    }

#line 177
    return _S8;
}


#line 42 "Grade.slang"
[[kernel]] void grade(uint3 tid_0 [[thread_position_in_grid]], GripTile_0 constant* tile_1 [[buffer(1)]], texture2d<float, access::sample> source_1 [[texture(0)]], sampler bilinear_1 [[sampler(0)]], GradeValues_0 constant* values_1 [[buffer(0)]], texture2d<float, access::sample> curves_1 [[texture(1)]], texture2d<float, access::read_write> destination_1 [[texture(2)]])
{

#line 42
    thread KernelContext_0 kernelContext_6;

#line 42
    (&kernelContext_6)->tile_0 = tile_1;

#line 42
    (&kernelContext_6)->source_0 = source_1;

#line 42
    (&kernelContext_6)->bilinear_0 = bilinear_1;

#line 42
    (&kernelContext_6)->values_0 = values_1;

#line 42
    (&kernelContext_6)->curves_0 = curves_1;

#line 42
    (&kernelContext_6)->destination_0 = destination_1;

    uint2 _S12 = tid_0.xy;

#line 44
    bool _S13 = gripInsideTile_0(_S12, &kernelContext_6);

#line 44
    if(!_S13)
    {
        return;
    }

#line 46
    float2 _S14 = gripImagePixel_0(_S12, &kernelContext_6);

#line 46
    float2 _S15 = gripTexCoord_0(0U, _S14, &kernelContext_6);


    float4 _S16 = (((&kernelContext_6)->source_0).sample(((&kernelContext_6)->bilinear_0), (_S15), level((0.0f))));

#line 49
    thread float4 color_0 = _S16;

#line 49
    float4 _S17 = gripLevels_0(_S16, &kernelContext_6);

#line 49
    float _S18 = curve_0(int(0), _S17.x, &kernelContext_6);

#line 49
    float _S19 = curve_0(int(1), _S18, &kernelContext_6);

    color_0.x = _S19;

#line 51
    float _S20 = curve_0(int(0), _S17.y, &kernelContext_6);

#line 51
    float _S21 = curve_0(int(2), _S20, &kernelContext_6);
    color_0.y = _S21;

#line 52
    float _S22 = curve_0(int(0), _S17.z, &kernelContext_6);

#line 52
    float _S23 = curve_0(int(3), _S22, &kernelContext_6);
    color_0.z = _S23;
    color_0.w = _S17.w;
    (&kernelContext_6)->destination_0.write(color_0,_S12);
    return;
}

