/* FxGripShader
{
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        // The pass starts from the region, and keyframes the center.
        { id: 1, type: "objecttracker", name: "Tracker",
          default: { lowerLeftParameterID: 2, upperRightParameterID: 3, centerParameterID: 4 } },
        // 200 pixels square in the middle of an HD picture.
        { id: 2, type: "point", name: "Region Lower Left", key: "lowerLeft", pixelUnits: true, x: 0.447917, y: 0.407407 },
        { id: 3, type: "point", name: "Region Upper Right", key: "upperRight", pixelUnits: true, x: 0.552083, y: 0.592593 },
        { id: 4, type: "point", name: "Light Center", key: "center", pixelUnits: true, x: 0.5, y: 0.5, description: "Track keyframes it." },
        { id: 5, type: "analyzer", name: "Track", title: "Track" },
        { id: 6, type: "percent", name: "Darkness", key: "darkness", default: 0.75, minimum: 0, maximum: 1 },
    ],
}
*/

struct FollowUniforms {
	float2 lowerLeft;
	float2 upperRight;
	float2 center;
	float darkness;
};

// Point parameters arrive in pixels of the image. The light has the size of the region.
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant FollowUniforms &follow [[buffer(0)]])
{
	constexpr sampler nearest(filter::nearest);
	float4 color = source.sample(nearest, in.texCoord);
	const float2 reach = abs(follow.upperRight - follow.lowerLeft) / 2;
	const float2 away = abs(in.imagePixel - follow.center);
	if (away.x >= reach.x || away.y >= reach.y) {
		color.rgb *= 1 - follow.darkness;
	}
	return color;
}
