/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Gain", key: "gain", default: 1, minimum: 0, maximum: 100, slidermin: 0, slidermax: 4, delta: 0.01 },
        { id: 2, type: "toggle", name: "Clip to White", key: "clip", default: false, description: "Version 1 always did." },
        // Version 1 had the gain here. The parameter stays, so that a host reads its value.
        { id: 3, type: "float", name: "Gain (Version 1)", default: 1, minimum: 0, maximum: 100, flags: ["hidden"] },
    ],
}
*/

struct ProductValues {
	float gain;
	bool clip;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ProductValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler nearest(filter::nearest);
	float4 color = source.sample(nearest, in.texCoord);
	color.rgb *= values.gain;
	return values.clip ? float4(min(color.rgb, 1.0), color.a) : color;
}
