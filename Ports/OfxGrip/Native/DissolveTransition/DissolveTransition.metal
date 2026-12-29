/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "imageref", name: "To", key: "to", description: "The image the dissolve ends on" },
        { id: 2, type: "float", name: "Progress", key: "progress", default: 0.5, minimum: 0, maximum: 1, delta: 0.01,
          description: "Animate it from 0 to 1" },
        { id: 3, type: "float", name: "Dissolve Speed", key: "speed", default: 1, minimum: 1, maximum: 5, delta: 0.01,
          description: "How many times faster than Progress the dissolve runs" },
    ],
}
*/

struct DissolveValues {
	float progress;
	float speed;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 texture2d<float> to [[texture(1)]],
									 constant DissolveValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler bilinear(filter::linear, address::clamp_to_zero);
	return mix(source.sample(bilinear, in.texCoord), to.sample(bilinear, fxGripShaderTexCoord(tile, 1, in.imagePixel)),
			   min(1.0, values.progress * values.speed));
}
