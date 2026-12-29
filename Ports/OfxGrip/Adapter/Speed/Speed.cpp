// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Speed: plays its source faster or slower, and blends the two nearest frames.
//
// Shows `RetimerEffect`. In a host's Retimer context the host states the source time. The effect also
// runs as a filter, where it finds the time from its own parameter. The base asks for the frames,
// blends them on the CPU or a GPU, and skips the render where the time is on a frame.
#include <ofxgrip/ofx/archetypes/RetimerEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>
#include <ofxgrip/ofx/effect/RenderStage.hpp>

using namespace ofxgrip;

namespace {

class Speed final : public RetimerEffect {
protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Speed";
		effect.grouping = "OfxGrip Examples";
		effect.contexts = {EffectKind::Retimer, EffectKind::Filter};
		effect.metalRender = renderStageRunsOn(GpuApi::Metal);
		effect.openCLRender = renderStageRunsOn(GpuApi::OpenCL);
		effect.cudaRender = renderStageRunsOn(GpuApi::Cuda);
	}
	void declare(ContextDescriptor& context) override
	{
		if (context.context() == EffectKind::Filter) {
			speed_ = context.params().addDouble("speed").label("Speed").defaultValue(1).range(-100, 100).displayRange(0, 4);
			anchor_ = context.params().addDouble("anchor").label("Anchor Frame").hint("The frame that stays in its place.").displayRange(0, 1000);
		}
	}
	Time sourceTime(const RenderSnapshot& snapshot) const override
	{
		if (snapshot.info().sourceTime) {
			return *snapshot.info().sourceTime;
		}
		const double anchor = anchor_.in(snapshot);
		return anchor + (snapshot.info().time - anchor) * speed_.in(snapshot, 1);
	}

private:
	DoubleParam speed_;
	DoubleParam anchor_;
};

void registerEffects()
{
	registerEffect<Speed>({.identifier = "com.belisoful.ofxgrip.examples.speed"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
