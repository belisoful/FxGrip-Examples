// Blends the image with a color and lays a second image over it in the mode Difference.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "percent", name: "Color Blend", key: "colorBlend", default: 0.5, minimum: 0, maximum: 1 },
		{ id: 2, type: "rgb", name: "Color", key: "color", default: [0.5, 1, 1] },
		{ id: 3, type: "group", name: "Second Layer", flags: ["collapsed"], parameters: [
			{ id: 4, type: "percent", name: "Layer Blend", key: "layerBlend", default: 1, minimum: 0, maximum: 1 },
			{ id: 5, type: "imageref", name: "Layer", key: "layer" },
		] },
	],
	values: [
		{ key: "middle", type: "point" },
		{ key: "hasLayer", type: "toggle", image: "layer" },
		{ key: "layerBounds", type: "rgba", image: "layer" },
	],
	placements: [
		{ image: "layer", position: "middle", grows: false },
	],
	output: "clip",
}
*/

struct TransformerValues {
	float colorBlend;
	float3 color;
	float layerBlend;
	float2 middle;
	bool hasLayer;
	float4 layerBounds;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 texture2d<float> layer [[texture(1)]],
									 constant TransformerValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	float4 over = color;
	if (values.hasLayer) {
		// The image keeps to whole pixels. An odd one goes to the right and to the bottom.
		const float2 gap = float2(values.layerBounds.x - tile.imageBounds.x, tile.imageBounds.w - values.layerBounds.w);
		const float2 odd = gap - trunc(gap);
		over = layer.sample(exact, fxGripShaderTexCoord(tile, 1, in.imagePixel + float2(odd.x, -odd.y)));
	}
	const float3 mixed = mix(fxGripShaderStraight(color).rgb, values.color, values.colorBlend);
	const float3 out = mix(mixed, abs(mixed - fxGripShaderStraight(over).rgb), values.layerBlend * over.a);
	return fxGripShaderPremultiplied(float4(out, color.a));
}
