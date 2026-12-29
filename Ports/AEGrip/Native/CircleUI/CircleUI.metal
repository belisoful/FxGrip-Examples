// Fills an ellipse with green.

/* FxGripShader
{
	parameters: [
		{ id: 1, type: "float", name: "X Radius", key: "radiusX", default: 50, minimum: 0, maximum: 4000, slidermin: 0, slidermax: 250 },
		{ id: 2, type: "float", name: "Y Radius", key: "radiusY", default: 50, minimum: 0, maximum: 4000, slidermin: 0, slidermax: 250 },
		{ id: 3, type: "point", name: "Center", key: "center", pixelUnits: true, x: 0.5, y: 0.5 },
	],
}
*/

struct CircleUIValues {
	float radiusX;
	float radiusY;
	float2 center;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant CircleUIValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	// The radii count full-size pixels. `pixelUnits` would scale both of them by the width's scale.
	const float2 radius = float2(values.radiusX, values.radiusY) * tile.pixelScale;
	if (radius.x == 0.0 || radius.y == 0.0) {
		return color;
	}
	return length_squared((in.imagePixel - values.center) / radius) < 1.0 ? float4(0.0, color.a, 0.0, color.a) : color;
}
