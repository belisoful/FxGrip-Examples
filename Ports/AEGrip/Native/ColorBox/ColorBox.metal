// Mixes the picture evenly with a color.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		// Type 1000 is ColorBoxParameter.
		{ id: 1, type: 1000, name: "Color", flags: ["customui"] },
	],
	values: [
		{ key: "color", type: "rgb" },
	],
}
*/

struct ColorBoxValues {
	float3 color;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ColorBoxValues &values [[buffer(0)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	return float4((color.rgb + values.color * color.a) / 2.0, color.a);
}
