/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Translate X", key: "translateX", default: 0, minimum: -100000, maximum: 100000, slidermin: -1000, slidermax: 1000, delta: 1 },
        { id: 2, type: "float", name: "Translate Y", key: "translateY", default: 0, minimum: -100000, maximum: 100000, slidermin: -1000, slidermax: 1000, delta: 1 },
        { id: 3, type: "angle", name: "Rotate", key: "rotation", default: 0, minimum: -36000, maximum: 36000, description: "Counterclockwise" },
        { id: 4, type: "float", name: "Scale X", default: 1, minimum: -100, maximum: 100, slidermin: 0, slidermax: 10, delta: 0.01 },
        { id: 5, type: "float", name: "Scale Y", default: 1, minimum: -100, maximum: 100, slidermin: 0, slidermax: 10, delta: 0.01, flags: ["disabled"] },
        { id: 6, type: "toggle", name: "Uniform", default: true, description: "Scales both directions by Scale X",
          targetpreset: { "0": { flags: { "5": "-disabled" } }, "1": { flags: { "5": "+disabled" } } } },
        { id: 7, type: "float", name: "Skew X", key: "skewX", default: 0, minimum: -100, maximum: 100, slidermin: -1, slidermax: 1, delta: 0.01 },
        { id: 8, type: "float", name: "Skew Y", key: "skewY", default: 0, minimum: -100, maximum: 100, slidermin: -1, slidermax: 1, delta: 0.01 },
        { id: 9, type: "point", name: "Center", key: "center", x: 0.5, y: 0.5 },
        { id: 10, type: "menu", name: "Filter", key: "filterMode", items: ["Nearest", "Linear", "Cubic"], default: 2,
          description: "How the moved image is read between its pixels" },
        { id: 11, type: "imageref", name: "Mask", key: "mask" },
        { id: 12, type: "toggle", name: "Invert Mask", key: "invertMask", default: false, description: "Applies the effect outside the mask" },
        { id: 13, type: "float", name: "Mix", key: "amount", description: "Blends the source, at 0, with the effect, at 1",
          default: 1, minimum: 0, maximum: 1, delta: 0.01 },
    ],
    // The effect works out the scale, which Uniform decides, and the reach of the filter.
    values: [
        { key: "scale", type: "point" },
        { key: "reach", type: "float" },
        { key: "translation", type: "point", from: ["translateX", "translateY"] },
        { key: "skew", type: "point", from: ["skewX", "skewY"] },
    ],
    placements: [
        { image: "source", position: "center", anchor: "center", scale: "scale", skew: "skew", rotation: "rotation", translation: "translation" },
    ],
    grow: "reach",
    mask: { image: "mask", invert: "invertMask", mix: "amount" },
}
*/

struct MoveValues {
	int filterMode;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant MoveValues &values [[buffer(0)]])
{
	constexpr sampler nearest(filter::nearest, address::clamp_to_zero);
	constexpr sampler bilinear(filter::linear, address::clamp_to_zero);
	switch (values.filterMode) {
		case 0: return source.sample(nearest, in.texCoord);
		case 1: return source.sample(bilinear, in.texCoord);
		default: return fxGripShaderSampleCubic(source, in.texCoord);
	}
}
