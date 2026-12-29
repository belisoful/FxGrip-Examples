/* FxGripShader
{
    // Vectors are not light: their numbers stay as they are.
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "float", name: "Scale X", key: "scaleX", default: 1, minimum: -1000, maximum: 1000, slidermin: 0, slidermax: 4, delta: 0.01 },
        { id: 2, type: "float", name: "Scale Y", key: "scaleY", default: 1, minimum: -1000, maximum: 1000, slidermin: 0, slidermax: 4, delta: 0.01 },
        { id: 3, type: "toggle", name: "Show Motion", key: "showMotion", default: false,
          description: "Shows the length of the scaled motion in place of the vectors, 1 for 100 pixels." },
    ],
}
*/

struct VectorScaleValues {
	float scaleX;
	float scaleY;
	bool showMotion;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant VectorScaleValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	// Vectors of two pixels do not mix.
	constexpr sampler nearest(filter::nearest, address::clamp_to_zero);
	float4 color = source.sample(nearest, in.texCoord);
	float2 motion = color.rg * float2(values.scaleX, values.scaleY);
	return values.showMotion ? float4(float3(length(motion) / 100.0), 1.0) : float4(motion, color.ba);
}
