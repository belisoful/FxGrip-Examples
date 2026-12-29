// Shows a color around the image.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "integer", name: "Border", default: 50, minimum: 0, maximum: 100 },
		{ id: 2, type: "rgb", name: "Color", default: [0.5, 1, 1] },
		{ id: 3, type: "toggle", name: "Scale with Resolution", default: true },
		{ id: 4, type: "toggle", name: "Color of the First Light", default: false },
	],
	values: [
		{ key: "border", type: "rgb" },
		// The left, bottom, right, and top of the image, in pixels.
		{ key: "image", type: "rgba", image: "source" },
	],
}
*/

struct ResizerValues {
	float3 border;
	float4 image;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ResizerValues &values [[buffer(0)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	if (any(in.imagePixel < values.image.xy) || any(in.imagePixel > values.image.zw)) {
		return float4(values.border, 1.0);
	}
	return source.sample(exact, in.texCoord);
}
