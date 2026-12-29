/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Shutter", key: "shutter", default: 4, minimum: 0, maximum: 100, slidermin: 0, slidermax: 2, delta: 0.01,
          description: "How long the shutter is open, in frames" },
        { id: 2, type: "menu", name: "Shutter Phase", key: "phase", items: ["Centered", "Start", "End", "Custom"], default: 0,
          description: "Where the open time lies around the frame",
          targetpreset: { "3": { flags: { "3": "-disabled" } }, "default": { flags: { "3": "+disabled" } } } },
        { id: 3, type: "float", name: "Shutter Offset", key: "opens", default: 0, minimum: -100, maximum: 100, slidermin: -1, slidermax: 1, delta: 0.01,
          flags: ["disabled"], description: "When the shutter opens, in frames from the frame's time" },
        { id: 4, type: "integer", name: "Shutter Samples", key: "samples", default: 4, minimum: 1, maximum: 64, description: "The images averaged into one frame" },
        { id: 5, type: "toggle", name: "Red", key: "red", default: true, description: "Applies the effect to this channel" },
        { id: 6, type: "toggle", name: "Green", key: "green", default: true, description: "Applies the effect to this channel" },
        { id: 7, type: "toggle", name: "Blue", key: "blue", default: true, description: "Applies the effect to this channel" },
        { id: 8, type: "toggle", name: "Alpha", key: "alpha", default: true, description: "Applies the effect to this channel" },
    ],
    // A frame for each sample of the shutter, which sees nothing outside the clip.
    values: [
        { key: "offsets", type: "float", count: 64,
          shutter: { length: "shutter", phase: "phase", offset: "opens", samples: "samples" } },
        { key: "seen", type: "toggle", image: "trail", count: 64 },
    ],
    frames: [
        { key: "trail", offset: "offsets" },
    ],
}
*/

struct TrailValues {
	bool seen[64];
	bool red;
	bool green;
	bool blue;
	bool alpha;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 array<texture2d<float>, 64> trail [[texture(1)]],
									 constant TrailValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler nearest(filter::nearest, address::clamp_to_zero);
	const float4 now = source.sample(nearest, in.texCoord);
	const float2 at = fxGripShaderTexCoord(tile, 1, in.imagePixel);
	float4 sum = 0.0;
	float count = 0.0;
	for (int i = 0; i < 64; i++) {
		if (values.seen[i]) {
			sum += trail[i].sample(nearest, at);
			count += 1.0;
		}
	}
	const bool4 applies = bool4(values.red, values.green, values.blue, values.alpha) && count > 0.0;
	return select(now, sum / max(count, 1.0), applies);
}
