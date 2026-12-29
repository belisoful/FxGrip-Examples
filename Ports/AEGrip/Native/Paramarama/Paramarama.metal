// Sharpens with the four neighbors of a pixel. The first control sets the strength; the others show what there is.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "integer", name: "An Integer Slider", key: "amount", default: 93, minimum: 0, maximum: 100 },
		{ id: 2, type: "rgb", name: "A Color", default: [0.4, 0.5, 0.6] },
		{ id: 3, type: "float", name: "A Float Slider", default: 27.62, minimum: 2.387, maximum: 987.653, delta: 0.01 },
		{ id: 4, type: "toggle", name: "A Checkbox: Pick Me", default: false },
		{ id: 5, type: "angle", name: "An Angle", default: 0, minimum: -3600, maximum: 3600 },
		{ id: 6, type: "menu", name: "A Popup", default: 0, items: ["One", "Two", "Three", "Four", "Five"] },
		{ id: 7, type: "point", name: "A 3D Point", x: 0.5, y: 0.5 },
		{ id: 9, type: "float", name: "The Depth of the Point", default: 0, minimum: -100000, maximum: 100000, slidermin: -1000, slidermax: 1000 },
		{ id: 8, type: "button", name: "Press Me", selector: "clickPressMe" },
		{ id: 10, type: "status", name: "Message" },
	],
	margin: 1,
}
*/

#include "Sharpen.metal"

struct ParamaramaValues {
	int amount;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant ParamaramaValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	if (values.amount == 0) {
		return SharpenPixel(source, tile, in.imagePixel);
	}
	// The strength has six steps above none.
	return fxGripShaderPremultiplied(Sharpen(source, tile, in.imagePixel, float(1 + values.amount / 16)));
}
