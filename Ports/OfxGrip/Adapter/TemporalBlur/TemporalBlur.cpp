// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// TemporalBlur: what the TemporalBlur sample of DaVinci Resolve does, as a native OfxGrip effect.
//
// Shows a kernel that reads other frames of the source. Its metadata declares the sliders and the
// frames, and the base class names the frames to the host before the render.
#include <ofxgrip/ofx/archetypes/KernelImageEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

using namespace ofxgrip;

OFXGRIP_DECLARE_KERNEL(FramesKernel);

namespace {

class TemporalBlur final : public KernelImageEffect {
public:
	TemporalBlur() : KernelImageEffect(programs()) {}

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Temporal Blur (Resolve Sample)";
		effect.grouping = "OfxGrip Examples/Resolve";
		effect.description = "Blends each frame with an earlier and a later one";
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
	registerEffect<TemporalBlur>({.identifier = "com.belisoful.ofxgrip.examples.resolve.temporalblur"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
