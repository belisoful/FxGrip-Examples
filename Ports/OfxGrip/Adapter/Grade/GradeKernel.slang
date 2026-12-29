// GradeKernel.slang
// Copyright © 2026 Belisoful. MIT License.
//
// Applies levels and curves. The curves arrive as a texture with one row for each curve. README.md has
// the command that generates the files beside this one.
import GripKernel;

/* FxGripShader
{
    parameters: [
        { id: 1, type: "curves", name: "Curves", key: "curves", tags: ["look"],
          curves: [ { key: "luma", label: "Luma" }, { key: "red", label: "Red" }, { key: "green", label: "Green" }, { key: "blue", label: "Blue" } ] },
    ],
    // The effect makes them from its levels.
    values: [
        { key: "blackIn", type: "rgba" },
        { key: "whiteIn", type: "rgba" },
        { key: "gamma", type: "rgba" },
        { key: "blackOut", type: "rgba" },
        { key: "whiteOut", type: "rgba" },
        { key: "sharedIn", type: "rgba" },
        { key: "sharedOut", type: "rgba" },
    ],
}
*/

/// The first five hold red, green, blue, and alpha. `sharedIn` holds the black point, the white point,
/// and the gamma of the RGB channel. `sharedOut` holds its output black and white.
struct GradeValues
{
    float4 blackIn;
    float4 whiteIn;
    float4 gamma;
    float4 blackOut;
    float4 whiteOut;
    float4 sharedIn;
    float4 sharedOut;
};

ConstantBuffer<GradeValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
Texture2D<float4> curves;
RWTexture2D<float4> destination;
SamplerState bilinear;

float curve(int row, float x)
{
    // A texel holds the curve at its center.
    return curves.SampleLevel(bilinear, float2(x, (float(row) + 0.5) / 4.0), 0).r;
}

float4 mapLevels(float4 x, float4 blackIn, float4 whiteIn, float4 gamma, float4 blackOut, float4 whiteOut)
{
    float4 level = saturate((x - blackIn) / max(whiteIn - blackIn, float4(1e-4)));
    return lerp(blackOut, whiteOut, pow(level, 1.0 / max(gamma, float4(1e-4))));
}

[shader("compute")]
[numthreads(8, 8, 1)]
void grade(uint3 tid : SV_DispatchThreadID)
{
    if (!gripInsideTile(tile, tid.xy))
    {
        return;
    }
    float2 pixel = gripImagePixel(tile, tid.xy);
    float4 color = source.SampleLevel(bilinear, gripTexCoord(tile, 0, pixel), 0);
    float4 own = mapLevels(color, values.blackIn, values.whiteIn, values.gamma, values.blackOut, values.whiteOut);
    float4 level = mapLevels(own, values.sharedIn.xxxx, values.sharedIn.yyyy, values.sharedIn.zzzz, values.sharedOut.xxxx, values.sharedOut.yyyy);
    color.r = curve(1, curve(0, level.r));
    color.g = curve(2, curve(0, level.g));
    color.b = curve(3, curve(0, level.b));
    color.a = own.a;
    destination[tid.xy] = color;
}
