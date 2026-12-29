/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "rgb", name: "Tint", key: "tint", default: { red: 1, green: 1, blue: 1, alpha: 1 },
          description: "The companion sets it." },
        { id: 2, type: "status", name: "Companion", description: "Whether a companion runs." },
    ],
}
*/

struct RemoteValues {
	float3 tint;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant RemoteValues &values [[buffer(0)]])
{
	constexpr sampler nearest(filter::nearest);
	float4 color = source.sample(nearest, in.texCoord);
	color.rgb *= values.tint;
	return color;
}
