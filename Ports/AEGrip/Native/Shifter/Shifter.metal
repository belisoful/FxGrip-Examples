// Mixes the image with a copy of itself that is moved. The copy is read between pixels.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		// Where the middle of the copy goes.
		{ id: 1, type: "point", name: "Offset", key: "offset", pixelUnits: true, x: 0.1, y: 0.9 },
		{ id: 2, type: "percent", name: "Opacity", key: "opacity", default: 0.5, minimum: 0, maximum: 1 },
	],
}
*/

struct ShifterValues {
	float2 offset;
	float opacity;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ShifterValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	constexpr sampler between(filter::linear, address::clamp_to_zero);
	const float2 center = (tile.imageBounds.xy + tile.imageBounds.zw) / 2.0;
	const float4 still = source.sample(exact, in.texCoord);
	const float4 moved = source.sample(between, fxGripShaderTexCoord(tile, 0, in.imagePixel - (values.offset - center)));
	return mix(still, moved, values.opacity);
}
