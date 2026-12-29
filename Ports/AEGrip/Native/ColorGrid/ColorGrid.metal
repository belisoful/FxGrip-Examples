// Mixes nine parts of the picture evenly with nine colors.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		// Type 1001 is ColorGridParameter.
		{ id: 1, type: 1001, name: "Color Grid", flags: ["customui", "fullviewwidth"] },
	],
	values: [
		{ key: "cells", type: "rgb", count: 9 },
	],
}
*/

struct ColorGridValues {
	float3 cells[9];
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ColorGridValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	// Counted from the upper left.
	const int2 size = int2(tile.imageBounds.zw - tile.imageBounds.xy);
	const int2 place = int2(in.imagePixel.x - tile.imageBounds.x, tile.imageBounds.w - in.imagePixel.y);
	const int2 cell = clamp(place * 3 / max(size, 1), 0, 2);
	return float4((color.rgb + values.cells[cell.y * 3 + cell.x] * color.a) / 2.0, color.a);
}
