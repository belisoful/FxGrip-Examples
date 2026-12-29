// Adds light to every channel.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "float", name: "Gain", key: "gain", default: 10, minimum: 0, maximum: 100, delta: 1 },
		// Does nothing, as in the After Effects sample.
		{ id: 2, type: "rgb", name: "Color", default: [0.5, 1, 1] },
	],
}
*/

struct SkeletonValues {
	float gain;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant SkeletonValues &values [[buffer(0)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	// The color is multiplied by its alpha, and so is the light.
	return float4(color.rgb + values.gain / 100.0 * color.a, color.a);
}
