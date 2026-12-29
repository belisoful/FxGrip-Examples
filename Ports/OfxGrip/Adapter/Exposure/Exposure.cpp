// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Exposure: a filter that brightens or darkens its source in stops.
//
// Shows `FilterEffect` with two blocks. `Unpremultiply` hands the filter color without the alpha
// product. `MaskMix` adds a mask clip and a mix, and the filter needs no code for either.
#include <ofxgrip/ofx/archetypes/FilterEffect.hpp>
#include <ofxgrip/ofx/components/MaskMix.hpp>
#include <ofxgrip/ofx/components/Unpremultiply.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

#include "Pixels.hpp"

#include <cmath>

using namespace ofxgrip;

namespace {

class Exposure final : public FilterEffect {
public:
	std::optional<Identical> identity(const IsIdentityArgs& args, const RenderSnapshot& snapshot) override
	{
		return stops_.in(snapshot) == 0 ? std::optional<Identical>(Identical{kClipSource, args.time}) : std::nullopt;
	}

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Exposure";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override
	{
		stops_ = context.params().addDouble("stops").label("Exposure").hint("In stops. Each stop doubles the light.").range(-20, 20).displayRange(-5, 5).increment(0.1).digits(2);
		context.add<Unpremultiply>();
		context.add<MaskMix>();
	}
	Error filter(RenderFrame& frame, const InputImage& source) override
	{
		const float gain = static_cast<float>(std::exp2(stops_.in(frame.snapshot)));
		return examples::draw(frame, [&](int x, int y) {
			const examples::Pixel in = examples::read(source.view, x, y);
			return examples::Pixel{in[0] * gain, in[1] * gain, in[2] * gain, in[3]};
		});
	}

private:
	DoubleParam stops_;
};

void registerEffects()
{
	registerEffect<Exposure>({.identifier = "com.belisoful.ofxgrip.examples.exposure"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
