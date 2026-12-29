// Sharpening with the four neighbors of a pixel. A shader that includes this needs a margin of 1.

// A pixel at the edge of the image stands for its missing neighbor.
static float4 SharpenPixel(texture2d<float> source, constant FxGripShaderTile &tile, float2 imagePixel)
{
	constexpr sampler exact(filter::nearest, address::clamp_to_edge);
	return source.sample(exact, fxGripShaderTexCoord(tile, 0, imagePixel));
}

// The sharpened straight color. The weights of the center and its neighbors add up to 1. The alpha stays: a
// sharpened alpha would leave the range from 0 to 1.
static float4 Sharpen(texture2d<float> source, constant FxGripShaderTile &tile, float2 imagePixel, float center)
{
	const float4 color = fxGripShaderStraight(SharpenPixel(source, tile, imagePixel));
	float3 around = float3(0.0);
	around += fxGripShaderStraight(SharpenPixel(source, tile, imagePixel + float2(-1.0, 0.0))).rgb;
	around += fxGripShaderStraight(SharpenPixel(source, tile, imagePixel + float2(1.0, 0.0))).rgb;
	around += fxGripShaderStraight(SharpenPixel(source, tile, imagePixel + float2(0.0, -1.0))).rgb;
	around += fxGripShaderStraight(SharpenPixel(source, tile, imagePixel + float2(0.0, 1.0))).rgb;
	return float4(color.rgb * center + around * (1.0 - center) / 4.0, color.a);
}
