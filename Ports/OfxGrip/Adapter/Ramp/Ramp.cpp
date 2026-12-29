// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Ramp: a generator that blends two colors from the bottom of its image to the top.
//
// Shows `GeneratorEffect`. The base adds the size controls, and `extent()` tells where the image is.
#include <ofxgrip/ofx/archetypes/GeneratorEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

#include "Pixels.hpp"

#include <algorithm>

using namespace ofxgrip;

namespace {

class Ramp final : public GeneratorEffect {
public:
	Error render(RenderFrame& frame) override
	{
		// A region is in canonical coordinates, and a pixel is in those of the render scale.
		const RectD region = extent().region(frame.snapshot);
		const double bottom = region.y1 * frame.args.renderScale.y;
		const double height = std::max((region.y2 - region.y1) * frame.args.renderScale.y, 1.0);
		const RGBA from = bottom_.in(frame.snapshot);
		const RGBA to = top_.in(frame.snapshot);
		return examples::draw(frame, [&](int, int y) {
			const double t = std::clamp((y + 0.5 - bottom) / height, 0.0, 1.0);
			const auto mix = [t](double a, double b) { return static_cast<float>(a + (b - a) * t); };
			const float alpha = mix(from.a, to.a);
			return examples::Pixel{mix(from.r, to.r) * alpha, mix(from.g, to.g) * alpha, mix(from.b, to.b) * alpha, alpha};
		});
	}

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Ramp";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override
	{
		bottom_ = context.params().addRGBA("bottom").label("Bottom").defaultValue({0, 0, 0, 1});
		top_ = context.params().addRGBA("top").label("Top").defaultValue({1, 1, 1, 1});
	}

private:
	RGBAParam bottom_;
	RGBAParam top_;
};

void registerEffects()
{
	registerEffect<Ramp>({.identifier = "com.belisoful.ofxgrip.examples.ramp"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
