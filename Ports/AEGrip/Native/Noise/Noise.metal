// Adds a random brightness to each pixel. A pixel's noise depends on its place and the frame alone, so a frame
// looks the same each time it renders.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "percent", name: "Noise", key: "strength", default: 0.1, minimum: 0, maximum: 10, slidermin: 0, slidermax: 1 },
	],
	values: [
		{ key: "frame", type: "integer" },
	],
}
*/

struct NoiseValues {
	float strength;
	int frame;
};

// A number from 0 to 1.
static float noiseAt(uint2 place, uint seed)
{
	uint h = place.x * 0x9E3779B1u ^ place.y * 0x85EBCA77u ^ seed * 0xC2B2AE3Du;
	h = (h ^ (h >> 15)) * 0x2C1B3C6Du;
	h = (h ^ (h >> 12)) * 0x297A2D39u;
	return float(h ^ (h >> 15)) / 4294967296.0;
}

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant NoiseValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	// Counted from the upper left.
	const uint2 place = uint2(in.imagePixel.x - tile.imageBounds.x, tile.imageBounds.w - in.imagePixel.y);
	const float light = noiseAt(place, uint(values.frame)) * values.strength;
	return float4(color.rgb + light * color.a, color.a);
}
