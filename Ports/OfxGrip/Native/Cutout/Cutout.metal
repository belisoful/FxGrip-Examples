/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        // The viewer has its control, so the inspector shows none. The path is in fractions of the image,
        // and starts from (100, 100) to (500, 400) of an HD picture.
        { id: 1, type: "pathdata", name: "Path", flags: ["hidden"], default: { closed: true, points: [
            [0.0520833333, 0.0925925926], [0.2604166667, 0.0925925926], [0.2604166667, 0.3703703704], [0.0520833333, 0.3703703704],
        ] } },
    ],
    buffers: ["outline"],
    values: [ { key: "count", type: "integer" } ],
}
*/

struct CutoutValues {
	int count;
};

// Keeps the part of the source inside a closed outline, whose points are fractions of the image.
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant CutoutValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]],
									 constant float2 *outline [[buffer(2)]])
{
	// Four samples a pixel smooth the edge.
	const float2 offsets[4] = {float2(0.375, 0.125), float2(0.875, 0.375), float2(0.125, 0.625), float2(0.625, 0.875)};
	float cover = 0;
	for (int s = 0; s < 4; s++) {
		const float2 at = fxGripShaderImageCoord(tile, in.imagePixel - 0.5 + offsets[s]);
		bool inside = false;
		float2 a = outline[max(values.count - 1, 0)];
		for (int i = 0; i < values.count; i++) {
			const float2 b = outline[i];
			if ((a.y > at.y) != (b.y > at.y) && at.x < a.x + (at.y - a.y) / (b.y - a.y) * (b.x - a.x)) {
				inside = !inside;
			}
			a = b;
		}
		cover += inside ? 0.25 : 0;
	}
	constexpr sampler nearest(filter::nearest);
	return source.sample(nearest, in.texCoord) * cover;
}
