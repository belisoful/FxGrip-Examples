// Sharpens with the four neighbors of a pixel and blends in a color.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "percent", name: "Sharpness", key: "amount", default: 0.5, minimum: 0, maximum: 1 },
		{ id: 2, type: "group", name: "Color Blend", flags: ["collapsed"], parameters: [
			{ id: 3, type: "percent", name: "Blend", key: "blend", default: 0.5, minimum: 0, maximum: 1 },
			{ id: 4, type: "rgb", name: "Color", key: "color", default: [1, 0, 1] },
		] },
	],
	margin: 1,
}
*/

#include "Sharpen.metal"

struct ConvolutrixValues {
	float amount;
	float blend;
	float3 color;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ConvolutrixValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	if (values.amount == 0.0) {
		return SharpenPixel(source, tile, in.imagePixel);
	}
	const float4 sharp = Sharpen(source, tile, in.imagePixel, 1.0 + 4.0 * values.amount);
	// The color is opaque, so the alpha moves toward 1 with it.
	return fxGripShaderPremultiplied(mix(sharp, float4(values.color, 1.0), values.blend));
}
