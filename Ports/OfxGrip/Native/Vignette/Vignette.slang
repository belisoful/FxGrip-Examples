// Vignette.slang
//
// Darkens the corners of an image. Vignette.m has the command that makes Vignette.metal and Vignette.json.
import GripKernel;

/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Amount", key: "amount", default: 0.5, minimum: 0, maximum: 1, description: "How dark the corners get" },
        { id: 2, type: "group", name: "Shape", parameters: [
            { id: 3, type: "float", name: "Radius", key: "radius", default: 0.5, minimum: 0, maximum: 2, slidermax: 1,
              description: "Where the falloff starts, from the center at 0 to the corners at 1" },
            { id: 4, type: "float", name: "Softness", key: "softness", default: 0.5, minimum: 0, maximum: 2, slidermax: 1 },
        ] },
        { id: 5, type: "imageref", name: "Mask", key: "mask" },
        { id: 6, type: "toggle", name: "Invert Mask", key: "invertMask", default: false, description: "Applies the effect outside the mask" },
        { id: 7, type: "float", name: "Mix", key: "mixAmount", description: "Blends the source, at 0, with the effect, at 1",
          default: 1, minimum: 0, maximum: 1, delta: 0.01 },
    ],
    mask: { image: "mask", invert: "invertMask", mix: "mixAmount" },
}
*/

struct VignetteValues
{
    float amount;
    float radius;
    float softness;
};

ConstantBuffer<VignetteValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
RWTexture2D<float4> destination;
SamplerState bilinear;

[shader("compute")]
[numthreads(8, 8, 1)]
void vignette(uint3 tid : SV_DispatchThreadID)
{
    if (!gripInsideTile(tile, tid.xy))
    {
        return;
    }
    float2 imagePixel = gripImagePixel(tile, tid.xy);
    float4 color = source.SampleLevel(bilinear, gripTexCoord(tile, 0, imagePixel), 0);
    // From 0 at the center to 1 at the corners.
    float distance = length(gripImageCoord(tile, imagePixel) * 2.0 - 1.0) / sqrt(2.0);
    float dark = smoothstep(values.radius, values.radius + max(values.softness, 0.0001), distance);
    destination[tid.xy] = float4(color.rgb * (1.0 - values.amount * dark), color.a);
}
