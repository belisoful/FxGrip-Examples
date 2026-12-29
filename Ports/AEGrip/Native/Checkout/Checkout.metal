// Shows a second image in the upper half of the frame.

/* FxGripShader
{
	parameters: [
		{ id: 1, type: "integer", name: "Frame Offset", key: "frameOffset", default: 0, minimum: -100, maximum: 100 },
		{ id: 2, type: "imageref", name: "Layer", key: "layer" },
		{ id: 3, type: "button", name: "More...", selector: "clickMore" },
		{ id: 4, type: "status", name: "About" },
	],
	frames: [
		{ key: "layerThen", image: "layer", offset: "frameOffset" },
		{ key: "inputThen", offset: "frameOffset" },
		// A filled well has no image at a time outside of its clip, so only this frame tells an empty one.
		{ key: "layerNow", image: "layer", offset: 0 },
	],
	values: [
		{ key: "corner", type: "point" },
		{ key: "hasLayer", type: "toggle", image: "layerNow" },
	],
	placements: [
		{ image: "layer", position: "corner", anchor: "corner", grows: false },
	],
	output: "clip",
}
*/

struct CheckoutValues {
	float2 corner;
	bool hasLayer;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 texture2d<float> layerThen [[texture(1)]],
									 texture2d<float> inputThen [[texture(2)]],
									 constant CheckoutValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float height = tile.imageBounds.w - tile.imageBounds.y;
	// An odd height leaves the middle row to the lower half.
	if (tile.imageBounds.w - in.imagePixel.y >= floor(height / 2.0)) {
		return source.sample(exact, in.texCoord);
	}
	return values.hasLayer ? layerThen.sample(exact, fxGripShaderTexCoord(tile, 1, in.imagePixel))
						   : inputThen.sample(exact, fxGripShaderTexCoord(tile, 2, in.imagePixel));
}
