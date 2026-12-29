// Corrects the gamma. A straight color to the power 1 / gamma, worked out for each pixel.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "float", name: "Gamma", key: "gamma", default: 1, minimum: 0, maximum: 2, delta: 0.01 },
	],
}
*/

struct GammaTableValues {
	float gamma;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant GammaTableValues &values [[buffer(0)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	if (values.gamma == 1.0 || color.a == 0.0) {
		return color;
	}
	// A gamma of 0 leaves white alone.
	const float power = 1.0 / max(values.gamma, 1.0e-6);
	return fxGripShaderPremultiplied(float4(pow(max(fxGripShaderStraight(color).rgb, 0.0), power), color.a));
}
