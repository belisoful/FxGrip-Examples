/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Speed", default: 1, minimum: -100, maximum: 100, slidermin: 0, slidermax: 4, delta: 0.01 },
        { id: 2, type: "float", name: "Anchor Frame", default: 0, minimum: -1000000, maximum: 1000000, slidermin: 0, slidermax: 1000, delta: 1,
          description: "The frame that stays in its place." },
    ],
    // The effect works out the offset for each frame.
    values: [
        { key: "offset", type: "float" },
        { key: "blend", type: "float", image: "after" },
    ],
    // The frame at the render time shows nowhere. It gives the output its size when the clip has neither.
    frames: [
        { key: "before", offset: "offset", round: "down" },
        { key: "after", offset: "offset", round: "up" },
    ],
}
*/

struct SpeedValues {
	float blend;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> before [[texture(1)]],
									 texture2d<float> after [[texture(2)]],
									 constant SpeedValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler bilinear(filter::linear, address::clamp_to_zero);
	return mix(before.sample(bilinear, fxGripShaderTexCoord(tile, 1, in.imagePixel)),
			   after.sample(bilinear, fxGripShaderTexCoord(tile, 2, in.imagePixel)), values.blend);
}
