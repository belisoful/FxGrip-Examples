// Mixes the picture evenly with a color. The result is opaque.

/* FxGripShader
{
	colorSpace: { transfer: "gamma" },
	parameters: [
		// The method changes the entries of Flavor. The rest of the change is here.
		{ id: 1, type: "menu", name: "Mode", default: 0, items: ["Basic", "Advanced"], flags: ["notanimatable"], selector: "manageMode", targetpreset: {
			"Basic": {
				values: { "2": 0, "3": { red: 0.35, green: 0.2, blue: 0.1 } },
				flags: { "3": "+hidden", "4": "+hidden", "5": "+hidden" },
			},
			"Advanced": {
				values: { "2": 0, "3": { red: 0.6, green: 0.8, blue: 0.45 } },
				flags: { "3": "-hidden", "4": "-hidden", "5": "-hidden" },
			},
		} },
		{ id: 2, type: "menu", name: "Flavor", default: 0, items: ["Chocolate", "Strawberry", "Sherbet"], flags: ["notanimatable"], targetpreset: {
			"Chocolate": { values: { "3": { red: 0.35, green: 0.2, blue: 0.1 } } },
			"Strawberry": { values: { "3": { red: 0.9, green: 0.35, blue: 0.45 } } },
			"Sherbet": { values: { "3": { red: 1, green: 0.65, blue: 0.3 } } },
			"Pistachio": { values: { "3": { red: 0.6, green: 0.8, blue: 0.45 } } },
			"Blueberry": { values: { "3": { red: 0.3, green: 0.35, blue: 0.7 } } },
			"Licorice": { values: { "3": { red: 0.1, green: 0.08, blue: 0.1 } } },
			"Lemon": { values: { "3": { red: 1, green: 0.95, blue: 0.4 } } },
		} },
		{ id: 3, type: "rgb", name: "Color", key: "color", default: [0.35, 0.2, 0.1], flags: ["hidden"] },
		{ id: 4, type: "float", name: "Amount", default: 28, minimum: 0, maximum: 100, delta: 1, flags: ["hidden"] },
		// Works as a button and springs back.
		{ id: 5, type: "toggle", name: "Set the Amount to 50%", default: false, resetvalue: false, flags: ["notanimatable", "hidden"], targetpreset: {
			"1": { values: { "4": 50 } },
		} },
	],
}
*/

struct SupervisorValues {
	float3 color;
};

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
									 texture2d<float> source [[texture(0)]],
									 constant SupervisorValues &values [[buffer(0)]])
{
	constexpr sampler exact(filter::nearest, address::clamp_to_zero);
	const float4 color = source.sample(exact, in.texCoord);
	return float4((fxGripShaderStraight(color).rgb + values.color) / 2.0, 1.0);
}
