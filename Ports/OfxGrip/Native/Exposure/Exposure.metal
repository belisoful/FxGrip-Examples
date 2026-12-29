/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Exposure", key: "stops", description: "In stops. Each stop doubles the light.",
          default: 0, minimum: -20, maximum: 20, slidermin: -5, slidermax: 5, delta: 0.1 },
        { id: 2, type: "imageref", name: "Mask", key: "mask" },
        { id: 3, type: "toggle", name: "Invert Mask", key: "invertMask", default: false, description: "Applies the effect outside the mask" },
        { id: 4, type: "float", name: "Mix", key: "amount", description: "Blends the source, at 0, with the effect, at 1",
          default: 1, minimum: 0, maximum: 1, delta: 0.01 },
    ],
    mask: { image: "mask", invert: "invertMask", mix: "amount" },
}
*/

struct ExposureValues {
	float stops;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ExposureValues &values [[buffer(0)]])
{
	constexpr sampler bilinear(filter::linear, address::clamp_to_zero);
	float4 color = source.sample(bilinear, in.texCoord);
	// A gain scales premultiplied color as it scales straight color.
	return float4(color.rgb * exp2(values.stops), color.a);
}
