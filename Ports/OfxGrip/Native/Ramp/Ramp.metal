/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 1, type: "rgba", name: "Bottom", key: "bottom", default: [0, 0, 0, 1] },
        { id: 2, type: "rgba", name: "Top", key: "top", default: [1, 1, 1, 1] },
    ],
}
*/

struct RampValues {
	float4 bottom;
	float4 top;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 constant RampValues &values [[buffer(0)]],
									 constant FxGripShaderTile &tile [[buffer(1)]])
{
	float4 color = mix(values.bottom, values.top, saturate(fxGripShaderImageCoord(tile, in.imagePixel).y));
	return float4(color.rgb * color.a, color.a);
}
