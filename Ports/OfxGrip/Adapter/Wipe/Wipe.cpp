// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Wipe: a transition whose edge crosses the frame at an angle.
//
// Shows `TransitionEffect`. The base reads the host's transition amount, and `blend` draws one frame
// of it. A transition without a `blend` of its own is a dissolve.
#include <ofxgrip/ofx/archetypes/TransitionEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

#include "Pixels.hpp"

#include <algorithm>
#include <cmath>
#include <numbers>

using namespace ofxgrip;

namespace {

class Wipe final : public TransitionEffect {
protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Wipe";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override
	{
		angle_ = context.params().addDouble("angle").label("Angle").hint("In degrees. At 0 the edge moves to the right.").range(-3600, 3600).displayRange(-180, 180);
		softness_ = context.params().addDouble("softness").label("Softness").defaultValue(0.1).range(0, 1);
	}
	Error blend(RenderFrame& frame, const InputImage& from, const InputImage& to, double amount) override
	{
		const double radians = angle_.in(frame.snapshot) * std::numbers::pi / 180;
		const double dx = std::cos(radians);
		const double dy = std::sin(radians);
		const double softness = std::max(softness_.in(frame.snapshot), 1e-6);
		const RectI& full = frame.output.desc.regionOfDefinition;
		const double width = std::max(full.x2 - full.x1, 1);
		const double height = std::max(full.y2 - full.y1, 1);
		// The edge runs over the frame's extent along the angle, from 0 to 1.
		const double low = std::min(dx, 0.0) + std::min(dy, 0.0);
		const double span = std::abs(dx) + std::abs(dy);
		const double edge = amount * (1 + softness);
		return examples::draw(frame, [&](int x, int y) {
			const double u = (x + 0.5 - full.x1) / width;
			const double v = (y + 0.5 - full.y1) / height;
			const double along = (u * dx + v * dy - low) / span;
			const float t = static_cast<float>(std::clamp((edge - along) / softness, 0.0, 1.0));
			const examples::Pixel a = examples::read(from.view, x, y);
			const examples::Pixel b = examples::read(to.view, x, y);
			examples::Pixel out;
			for (std::size_t c = 0; c < out.size(); ++c) {
				out[c] = a[c] + (b[c] - a[c]) * t;
			}
			return out;
		});
	}

private:
	DoubleParam angle_;
	DoubleParam softness_;
};

void registerEffects()
{
	registerEffect<Wipe>({.identifier = "com.belisoful.ofxgrip.examples.wipe"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
