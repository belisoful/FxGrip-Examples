// Moves the colors toward their average.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "float", name: "Mix Channels", key: "mixture", default: 10, minimum: 0, maximum: 200, delta: 1 },
		{ id: 2, type: "button", name: "Which Application?", selector: "clickWhichApplication" },
		{ id: 3, type: "status", name: "Application" },
	],
}
*/

struct PortableValues {
	float mixture;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant PortableValues &values [[buffer(0)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	// The average of premultiplied colors is the premultiplied average.
	const float average = (color.r + color.g + color.b) / 3.0;
	return float4(mix(color.rgb, float3(average), values.mixture / 100.0), color.a);
}
