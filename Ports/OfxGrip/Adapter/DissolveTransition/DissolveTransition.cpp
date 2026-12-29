// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// DissolveTransition: what the DissolveTransition sample of DaVinci Resolve does, as a native OfxGrip
// effect.
//
// Shows a transition that changes the host's progress and keeps the base's dissolve, which runs on
// the CPU, Metal, OpenCL, and CUDA.
#include <ofxgrip/ofx/archetypes/TransitionEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>
#include <ofxgrip/ofx/effect/RenderStage.hpp>

#include <algorithm>

using namespace ofxgrip;

namespace {

class DissolveTransition final : public TransitionEffect {
public:
	/*! A speed above 1 reaches the second clip early. */
	std::optional<Identical> identity(const IsIdentityArgs& args, const RenderSnapshot& snapshot) override
	{
		if (progress(snapshot, snapshot.info().transition.value_or(0)) >= 1) {
			return Identical{kClipSourceTo, std::nullopt};
		}
		return TransitionEffect::identity(args, snapshot);
	}

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Dissolve (Resolve Sample)";
		effect.grouping = "OfxGrip Examples/Resolve";
		effect.description = "Dissolves from one clip to the next";
		effect.depths = {BitDepth::Float};
		effect.hostFrameThreading = false;
		effect.multiResolution = false;
		effect.tiles = false;
		effect.metalRender = renderStageRunsOn(GpuApi::Metal);
		effect.openCLRender = renderStageRunsOn(GpuApi::OpenCL);
		effect.cudaRender = renderStageRunsOn(GpuApi::Cuda);
	}
	void declare(ContextDescriptor& context) override
	{
		speed_ = context.params().addDouble("dissolveSpeed").label("Dissolve Speed").hint("How many times faster than the transition the dissolve runs").defaultValue(1).range(1, 5).displayRange(1, 5).doubleType(DoubleType::Scale);
	}
	Error blend(RenderFrame& frame, const InputImage& from, const InputImage& to, double amount) override
	{
		return TransitionEffect::blend(frame, from, to, progress(frame.snapshot, amount));
	}

private:
	double progress(const RenderSnapshot& snapshot, double amount) const { return std::min(1.0, amount * speed_.in(snapshot, 1)); }
	DoubleParam speed_;
};

void registerEffects()
{
	registerEffect<DissolveTransition>({.identifier = "com.belisoful.ofxgrip.examples.resolve.dissolvetransition"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
