// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Vignette: darkens the corners of its source with a Slang kernel.
//
// Shows `KernelImageEffect`. The kernel's metadata declares the parameters, and one kernel source
// renders on the CPU, Metal, and CUDA.
#include <ofxgrip/ofx/archetypes/KernelImageEffect.hpp>
#include <ofxgrip/ofx/components/MaskMix.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

using namespace ofxgrip;

OFXGRIP_DECLARE_KERNEL(VignetteKernel);

namespace {

class Vignette final : public KernelImageEffect {
public:
	Vignette() : KernelImageEffect(programs()) {}

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Vignette";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override { context.add<MaskMix>(); }

private:
	static const KernelPrograms& programs()
	{
		static const KernelPrograms kernels({kernelRecordFor(OFXGRIP_KERNEL(VignetteKernel))});
		return kernels;
	}
};

void registerEffects()
{
	registerEffect<Vignette>({.identifier = "com.belisoful.ofxgrip.examples.vignette"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
