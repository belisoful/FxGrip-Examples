// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Title: draws a line of text over the source.
//
// Shows what an effect does with a text and with keyframes:
// - `textArea` centers the text on a point the user moves, and `drawText` draws it there, sharp at every
//   resolution.
// - `setKeyframeValues` writes a fade over the clip at a click, and `removeKeyframes` takes it away.
#include <ofxgrip/adapters/fxgrip/Effect.hpp>
#include <ofxgrip/adapters/fxgrip/Plugin.hpp>
#include <ofxgrip/ofx/effect/RenderComposite.hpp>

#include "Pixels.hpp"

namespace {

using namespace ofxgrip;
using namespace ofxgrip::fxgrip;

enum : ParameterId {
	kText = 1,
	kCenter,
	kSize,
	kColor,
	kOpacity,
	kFade,
	kNoFade,
};

EffectManifest manifest()
{
	EffectManifest m;
	m.identity.ofxId = "com.belisoful.ofxgrip.examples.title";
	m.identity.uuid = "5B0B1E52-64C1-4C39-9B62-7C4C7F0A2D12";
	m.identity.name = "Title";
	m.identity.grouping = "OfxGrip Examples/Features";
	m.version = Version{1, 0, 0};
	m.capabilities.depths = {BitDepth::UInt8, BitDepth::UInt16, BitDepth::Half, BitDepth::Float};
	m.parameters.push_back(ParameterSpec::stringParam(kText, "text", "Text", "Title"));
	ParameterSpec center = ParameterSpec::pointParam(kCenter, "center", "Center", {0.5, 0.5});
	center.fractionalDefault = true;
	m.parameters.push_back(center);
	m.parameters.push_back(ParameterSpec::floatParam(kSize, "size", "Size", 120, 1, 2000));
	m.parameters.push_back(ParameterSpec::rgbParam(kColor, "color", "Color", {1, 1, 1}));
	m.parameters.push_back(ParameterSpec::percentParam(kOpacity, "opacity", "Opacity", 1));
	m.parameters.push_back(ParameterSpec::buttonParam(kFade, "fade", "Fade In and Out", "fade"));
	m.parameters.push_back(ParameterSpec::buttonParam(kNoFade, "noFade", "Remove Fade", "noFade"));
	return m;
}

class Title final : public Effect {
public:
	Error onCreate() override
	{
		// The fade takes the first and the last tenth of the clip.
		setClickAction("fade", [this](ParameterId, Time) { return setKeyframeValues("opacity", {0, 1, 1, 0}, {0, 0.1, 0.9, 1}); });
		setClickAction("noFade", [this](ParameterId, Time) {
			if (const Error e = removeKeyframes("opacity"); !e.ok()) {
				return e;
			}
			return param(kOpacity)->setCurrent(Value(1.0));
		});
		return Error::none();
	}
	Error render(RenderContext& context) override
	{
		const InputImage* source = context.source();
		if (source == nullptr || !source->connected) {
			context.output.clear();
		} else if (const Error e = examples::draw(context, [&](int x, int y) { return examples::read(source->view, x, y); }); !e.ok()) {
			return e;
		}
		const RGB color = context.snapshot.rgb(kColor);
		TextStyle style;
		style.size = context.snapshot.number(kSize, 0);
		style.color = {color.r, color.g, color.b, context.snapshot.number(kOpacity, 0)};
		const std::string text = context.snapshot.string(kText);
		return drawText(context, text, style, textArea(text, style, context.snapshot.point(kCenter)));
	}
};

void registerPlugins()
{
	PluginRegistry::instance().registerFactory(std::make_unique<EffectFactoryFor<Title>>(manifest()));
}

}  // namespace

OFXGRIP_BUNDLE(registerPlugins)
