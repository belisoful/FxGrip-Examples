/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "imageref", name: "To", key: "to", description: "The image the wipe shows" },
        { id: 2, type: "float", name: "Progress", key: "progress", default: 0.5, minimum: 0, maximum: 1, delta: 0.01,
          description: "Animate it from 0 to 1" },
        { id: 3, type: "angle", name: "Angle", key: "angle", default: 0, minimum: -3600, maximum: 3600,
          description: "At 0 the edge moves to the right" },
        { id: 4, type: "float", name: "Softness", key: "softness", default: 0.1, minimum: 0, maximum: 1, delta: 0.01 },
    ],
}
*/

struct WipeValues {
	float progress;
	float angle;
	float softness;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 texture2d<float> to [[texture(1)]],
									 constant WipeValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	constexpr sampler bilinear(filter::linear, address::clamp_to_zero);
	float2 direction = float2(cos(values.angle), sin(values.angle));
	float softness = max(values.softness, 1e-6);
	// The edge runs over the frame along the angle, from 0 to 1.
	float low = min(direction.x, 0.0) + min(direction.y, 0.0);
	float span = abs(direction.x) + abs(direction.y);
	float along = (dot(fxGripShaderImageCoord(tile, in.imagePixel), direction) - low) / span;
	float shown = saturate((values.progress * (1.0 + softness) - along) / softness);
	return mix(source.sample(bilinear, in.texCoord), to.sample(bilinear, fxGripShaderTexCoord(tile, 1, in.imagePixel)), shown);
}
