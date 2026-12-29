// Inverts a channel of the red, green, and blue, of the hue, lightness, and saturation, or of the brightness and
// two color differences.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		// A line between the groups counts as an entry.
		{ id: 1, type: "menu", name: "Channel", key: "channel", default: 0, items: [
			"RGB", "Red", "Green", "Blue", "-",
			"HLS", "Hue", "Lightness", "Saturation", "-",
			"YIQ", "Luminance", "In Phase Chrominance", "Quadrature Chrominance", "-",
			"Alpha",
		] },
		{ id: 2, type: "percent", name: "Blend with Original", key: "blend", default: 0, minimum: 0, maximum: 1 },
	],
}
*/

struct SmartyPantsValues {
	int channel;
	float blend;
};

// Works on colors from 0 to 1. A brighter one counts as 1.
static float3 invertHls(float3 rgb, bool3 inverts)
{
	rgb = saturate(rgb);
	const float most = max3(rgb.r, rgb.g, rgb.b);
	const float least = min3(rgb.r, rgb.g, rgb.b);
	const float range = most - least;
	float lightness = (most + least) / 2.0;
	float saturation = range > 0.0 ? range / (1.0 - abs(2.0 * lightness - 1.0)) : 0.0;
	float hue = 0.0;
	if (range > 0.0) {
		hue = most == rgb.r ? (rgb.g - rgb.b) / range : most == rgb.g ? (rgb.b - rgb.r) / range + 2.0 : (rgb.r - rgb.g) / range + 4.0;
	}
	hue = inverts.x ? 3.0 - hue : hue;
	lightness = inverts.y ? 1.0 - lightness : lightness;
	saturation = inverts.z ? 1.0 - saturation : saturation;
	// Each color stands two steps from the next on a circle of six.
	float3 steps = fmod(hue - float3(0.0, 2.0, 4.0), float3(6.0));
	steps = abs(select(select(steps, steps - 6.0, steps > 3.0), steps + 6.0, steps < -3.0));
	const float chroma = saturation * min(lightness, 1.0 - lightness);
	return lightness + chroma * (2.0 * saturate(2.0 - steps) - 1.0);
}

static float3 invertYiq(float3 rgb, bool3 inverts)
{
	// The matrix of the NTSC television standard, and its inverse.
	float3 yiq = float3(dot(rgb, float3(0.299, 0.587, 0.114)),
						dot(rgb, float3(0.595716, -0.274453, -0.321263)),
						dot(rgb, float3(0.211456, -0.522591, 0.311135)));
	yiq = select(yiq, float3(1.0 - yiq.x, -yiq.yz), inverts);
	return float3(dot(yiq, float3(1.0, 0.9563, 0.6210)), dot(yiq, float3(1.0, -0.2721, -0.6474)), dot(yiq, float3(1.0, -1.1070, 1.7046)));
}

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant SmartyPantsValues &values [[buffer(0)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	const float3 straight = fxGripShaderStraight(color).rgb;
	if (values.channel == 15) {
		return fxGripShaderPremultiplied(float4(straight, 1.0 - color.a));
	}
	const int one = values.channel % 5;    // 0 inverts all three.
	const bool3 inverts = bool3(one == 0 || one == 1, one == 0 || one == 2, one == 0 || one == 3);
	float3 out;
	switch (values.channel / 5) {
		case 0: out = select(straight, 1.0 - straight, inverts); break;
		case 1: out = invertHls(straight, inverts); break;
		default: out = invertYiq(straight, inverts); break;
	}
	return fxGripShaderPremultiplied(float4(mix(out, straight, values.blend), color.a));
}
