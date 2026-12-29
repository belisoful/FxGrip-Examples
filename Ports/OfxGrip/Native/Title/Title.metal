/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "string", name: "Text", default: "Title" },
        { id: 2, type: "point", name: "Center", x: 0.5, y: 0.5 },
        { id: 3, type: "float", name: "Size", default: 120, minimum: 1, maximum: 2000, slidermax: 500, delta: 1 },
        { id: 4, type: "rgb", name: "Color", default: { red: 1, green: 1, blue: 1 } },
        { id: 5, type: "percent", name: "Opacity", default: 1, minimum: 0, maximum: 1 },
        { id: 6, type: "button", name: "Fade In and Out" },
        { id: 7, type: "button", name: "Remove Fade" },
    ],
}
*/

// The source as it is. The text goes on top of it.
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler nearest(filter::nearest);
	return source.sample(nearest, in.texCoord);
}
