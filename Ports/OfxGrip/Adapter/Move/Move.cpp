// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Move: moves, turns, scales, and skews its source.
//
// Shows `TransformEffect` with the `TransformParameters` block. The effect gives a matrix. The base
// draws the image on the CPU or a GPU, answers the regions, and gives Nuke the matrix in place of an
// image, so Nuke filters a chain of transforms once. The block draws the on-screen handles.
#include <ofxgrip/ofx/archetypes/TransformEffect.hpp>
#include <ofxgrip/ofx/components/MaskMix.hpp>
#include <ofxgrip/ofx/components/TransformParameters.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>
#include <ofxgrip/ofx/effect/RenderStage.hpp>

using namespace ofxgrip;

namespace {

class Move final : public TransformEffect {
public:
	Transform2D transform(const RenderSnapshot& snapshot) const override { return parameters_->matrix(snapshot); }

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Move";
		effect.grouping = "OfxGrip Examples";
		effect.overlay = true;
		effect.metalRender = renderStageRunsOn(GpuApi::Metal);
		effect.openCLRender = renderStageRunsOn(GpuApi::OpenCL);
		effect.cudaRender = renderStageRunsOn(GpuApi::Cuda);
	}
	void declare(ContextDescriptor& context) override
	{
		parameters_ = &context.add<TransformParameters>();
		declareFilter(context);
		context.add<MaskMix>();
	}

private:
	TransformParameters* parameters_{nullptr};
};

void registerEffects()
{
	registerEffect<Move>({.identifier = "com.belisoful.ofxgrip.examples.move"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
