// Inverts the colors, then changes their brightness, contrast, hue, and saturation.
import GripKernel;

/* FxGripShader
{
	// The matrix and the inversion are meant for gamma-encoded colors.
	colorSpace: { transfer: "gamma" },
	parameters: [
		{ id: 1, type: "float", name: "Brightness", key: "brightness", default: 0, minimum: -100, maximum: 100, delta: 1 },
		{ id: 2, type: "float", name: "Contrast", key: "contrast", default: 100, minimum: 0, maximum: 200, delta: 1 },
		{ id: 3, type: "angle", name: "Hue", key: "hue", default: 0, minimum: -3600, maximum: 3600 },
		{ id: 4, type: "float", name: "Saturation", key: "saturation", default: 100, minimum: 0, maximum: 200, delta: 1 },
	],
}
*/

struct ProcAmpValues {
	float brightness;
	float contrast;
	float hue;          // In radians.
	float saturation;
};

ConstantBuffer<ProcAmpValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
RWTexture2D<float4> destination;
SamplerState bilinear;

[shader("compute")]
[numthreads(8, 8, 1)]
void fxGripKernel(uint3 tid : SV_DispatchThreadID)
{
	if (!gripInsideTile(tile, tid.xy)) {
		return;
	}
	const float4 color = source.SampleLevel(bilinear, gripTexCoord(tile, 0, gripImagePixel(tile, tid.xy)), 0);
	float3 rgb = 1 - saturate(gripStraight(color).rgb);
	// The brightness and color differences of Rec. 601.
	float luma = dot(rgb, float3(0.299, 0.587, 0.114));
	const float u = (rgb.b - luma) / 1.772;
	const float v = (rgb.r - luma) / 1.402;
	luma = (luma * values.contrast + values.brightness) / 100;
	const float2 turn = float2(cos(values.hue), sin(values.hue)) * values.saturation / 100;
	const float2 chroma = float2(u * turn.x - v * turn.y, v * turn.x + u * turn.y);
	rgb = float3(luma + 1.402 * chroma.y, luma - 0.344136 * chroma.x - 0.714136 * chroma.y, luma + 1.772 * chroma.x);
	destination[tid.xy] = gripPremultiplied(float4(rgb, color.a));
}
