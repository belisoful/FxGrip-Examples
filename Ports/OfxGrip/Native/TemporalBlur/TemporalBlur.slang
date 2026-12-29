// TemporalBlur.slang
//
// Weighs a frame with one before it and one after it. TemporalBlur.m has the command that makes
// TemporalBlur.metal and TemporalBlur.json.
import GripKernel;

/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Blend", key: "blend", default: 0.5, minimum: 0, maximum: 1, delta: 0.1,
          description: "At 0 the later frame shows. At 1 the picture is black" },
        { id: 2, type: "integer", name: "Interval", key: "interval", default: 2, minimum: 0, maximum: 5,
          description: "How many frames away the other two are" },
    ],
    frames: [
        { key: "before", offset: -1, offsetParameter: "interval" },
        { key: "after", offset: 1, offsetParameter: "interval" },
    ],
}
*/

struct FramesValues
{
    float blend;
};

ConstantBuffer<FramesValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
Texture2D<float4> before;
Texture2D<float4> after;
RWTexture2D<float4> destination;
SamplerState bilinear;

[shader("compute")]
[numthreads(8, 8, 1)]
void blendFrames(uint3 tid : SV_DispatchThreadID)
{
    if (!gripInsideTile(tile, tid.xy))
    {
        return;
    }
    float2 imagePixel = gripImagePixel(tile, tid.xy);
    float4 now = source.SampleLevel(bilinear, gripTexCoord(tile, 0, imagePixel), 0);
    float4 earlier = before.SampleLevel(bilinear, gripTexCoord(tile, 1, imagePixel), 0);
    float4 later = after.SampleLevel(bilinear, gripTexCoord(tile, 2, imagePixel), 0);
    // The frames lie over black in the order earlier, now, later, and each lets `blend` of what is
    // under it through.
    float4 under = earlier * (1.0 - values.blend) * values.blend + now * (1.0 - values.blend);
    destination[tid.xy] = under * values.blend + later * (1.0 - values.blend);
}
