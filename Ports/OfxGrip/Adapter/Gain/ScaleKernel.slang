// ScaleKernel.slang
// Copyright © 2026 Belisoful. MIT License.
//
// Multiplies each channel by a factor of its own.
import GripKernel;

/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    values: [
        { key: "factors", type: "rgba" },
    ],
}
*/

struct ScaleValues
{
    float4 factors;
};

ConstantBuffer<ScaleValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
RWTexture2D<float4> destination;
SamplerState bilinear;

[shader("compute")]
[numthreads(8, 8, 1)]
void scale(uint3 tid : SV_DispatchThreadID)
{
    if (!gripInsideTile(tile, tid.xy))
    {
        return;
    }
    float4 color = source.SampleLevel(bilinear, gripTexCoord(tile, 0, gripImagePixel(tile, tid.xy)), 0);
    destination[tid.xy] = color * values.factors;
}
