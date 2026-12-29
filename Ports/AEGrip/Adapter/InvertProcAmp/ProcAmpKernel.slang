// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Inverts the colors, then changes their brightness, contrast, hue, and saturation. The render sets the
// block.
import GripKernel;

/* FxGripShader
{
	values: [
		{ key: "brightness", type: "float" },
		{ key: "contrast", type: "float" },
		{ key: "hueCosine", type: "float" },
		{ key: "hueSine", type: "float" },
	],
}
*/

struct ProcAmpValues {
	float brightness;
	float contrast;
	float hueCosine;    // Times the saturation.
	float hueSine;
};

ConstantBuffer<ProcAmpValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
RWTexture2D<float4> destination;
SamplerState bilinear;

[shader("compute")]
[numthreads(8, 8, 1)]
void procAmp(uint3 tid : SV_DispatchThreadID)
{
	if (!gripInsideTile(tile, tid.xy)) {
		return;
	}
	float4 color = source.SampleLevel(bilinear, gripTexCoord(tile, 0, gripImagePixel(tile, tid.xy)), 0);
	float3 rgb = 1.0 - saturate(color.rgb);
	// The brightness and color differences of Rec. 601.
	float luma = dot(rgb, float3(0.299, 0.587, 0.114));
	float u = (rgb.b - luma) / 1.772;
	float v = (rgb.r - luma) / 1.402;
	luma = luma * values.contrast + values.brightness;
	float2 chroma = float2(u * values.hueCosine - v * values.hueSine, v * values.hueCosine + u * values.hueSine);
	rgb = float3(luma + 1.402 * chroma.y, luma - 0.344136 * chroma.x - 0.714136 * chroma.y, luma + 1.772 * chroma.x);
	destination[tid.xy] = float4(rgb, color.a);
}
