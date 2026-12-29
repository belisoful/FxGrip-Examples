// Gain.slang
//
// Multiplies each channel by a factor of its own. Gain.m has the command that makes Gain.metal and Gain.json.
import GripKernel;

/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Scale", default: 1, minimum: 0, maximum: 10, delta: 0.1, description: "Scales the color" },
        { id: 2, type: "group", name: "Components", description: "A scale for each channel", parameters: [
            { id: 3, type: "toggle", name: "Scale Components", default: true, description: "Applies the scale of each channel",
              targetpreset: {
                  "0": { flags: { "4": "+disabled", "5": "+disabled", "6": "+disabled", "7": "+disabled" } },
                  "1": { flags: { "4": "-disabled", "5": "-disabled", "6": "-disabled", "7": "-disabled" } },
              } },
            { id: 4, type: "float", name: "Red", default: 1, minimum: 0, maximum: 10, delta: 0.1, description: "Scales the red channel" },
            { id: 5, type: "float", name: "Green", default: 1, minimum: 0, maximum: 10, delta: 0.1, description: "Scales the green channel" },
            { id: 6, type: "float", name: "Blue", default: 1, minimum: 0, maximum: 10, delta: 0.1, description: "Scales the blue channel" },
            { id: 7, type: "float", name: "Alpha", default: 1, minimum: 0, maximum: 10, delta: 0.1, description: "Scales the alpha channel" },
        ] },
    ],
    // The effect makes it from the sliders.
    values: [
        { key: "factors", type: "rgba" },
    ],
}
*/

struct GainValues
{
    float4 factors;
};

ConstantBuffer<GainValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
RWTexture2D<float4> destination;
SamplerState bilinear;

[shader("compute")]
[numthreads(8, 8, 1)]
void gain(uint3 tid : SV_DispatchThreadID)
{
    if (!gripInsideTile(tile, tid.xy))
    {
        return;
    }
    float4 color = source.SampleLevel(bilinear, gripTexCoord(tile, 0, gripImagePixel(tile, tid.xy)), 0);
    destination[tid.xy] = color * values.factors;
}
