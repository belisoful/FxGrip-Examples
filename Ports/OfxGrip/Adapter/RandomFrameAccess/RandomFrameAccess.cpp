// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// RandomFrameAccess: what the RandomFrameAccess sample of DaVinci Resolve does, as a native OfxGrip
// effect.
//
// Shows a render that reads frames it never named. The host is told that the clip has temporal access,
// and it fetches a frame when the render asks.
#include <ofxgrip/ofx/archetypes/KernelImageEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

using namespace ofxgrip;

OFXGRIP_DECLARE_KERNEL(FramesKernel);

namespace {

class RandomFrameAccess final : public KernelImageEffect {
public:
	RandomFrameAccess() : KernelImageEffect(programs()) {}

	std::optional<ClipFrames> framesNeeded(Time, const RenderSnapshot&) override { return std::nullopt; }

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Random Frame Access (Resolve Sample)";
		effect.grouping = "OfxGrip Examples/Resolve";
		effect.description = "Blends each frame with two the host was not told about";
		effect.depths = {BitDepth::Float};
		effect.hostFrameThreading = false;
		effect.multiResolution = false;
		effect.tiles = false;
	}

private:
	static const KernelPrograms& programs()
	{
		static const KernelPrograms kernels({kernelRecordFor(OFXGRIP_KERNEL(FramesKernel))});
		return kernels;
	}
};

void registerEffects()
{
	registerEffect<RandomFrameAccess>({.identifier = "com.belisoful.ofxgrip.examples.resolve.randomframeaccess"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
