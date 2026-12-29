// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Gain: what the Gain sample of DaVinci Resolve does, as a native OfxGrip effect.
//
// Shows a kernel whose values the effect computes from its parameters, a rule that enables four
// sliders, an identity, a drawing over the viewer, and the promise that lets Resolve put the effect
// into a LUT.
#include <ofxgrip/ofx/archetypes/KernelImageEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>
#include <ofxgrip/ofx/ext/Resolve.hpp>
#include <ofxgrip/ofx/features/Visibility.hpp>

#include <array>
#include <string>
#include <utility>

using namespace ofxgrip;

OFXGRIP_DECLARE_KERNEL(ScaleKernel);

namespace {

/*! A line, an ellipse, and a name at fixed places. */
class Drawing final : public OverlayControl {
public:
	using OverlayControl::OverlayControl;
	void drawForeground(DrawKit& kit, const OverlayGeometry&) override
	{
		kit.setColor({1.0f, 0.3f, 0.3f, 1.0f});
		kit.lines({{0, 0}, {100, 100}});
		kit.ellipse({100, 100}, {200, 200});
		kit.text("Gain", {200, 200}, OverlayTextAlign::LeftBottom);
	}
};

class Gain final : public KernelImageEffect {
public:
	Gain() : KernelImageEffect(programs()) {}

	std::optional<Identical> identity(const IsIdentityArgs&, const RenderSnapshot& snapshot) override
	{
		return factors(snapshot) == RGBA{1, 1, 1, 1} ? std::optional<Identical>(Identical{}) : std::nullopt;
	}
	std::unique_ptr<OverlayControl> createOverlay(OverlayParameters& parameters) override { return std::make_unique<Drawing>(parameters); }

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Gain (Resolve Sample)";
		effect.grouping = "OfxGrip Examples/Resolve";
		effect.description = "Scales the image, and each of its channels";
		effect.depths = {BitDepth::Float};
		effect.hostFrameThreading = false;
		effect.multiResolution = false;
		effect.tiles = false;
		effect.overlay = true;
		resolve::declareNoSpatialAwareness(effect);
	}

	void declare(ContextDescriptor& context) override
	{
		ParamSetDescriptor& params = context.params();
		const auto slider = [&params](const char* name, const char* label, const char* hint) {
			return params.addDouble(name).label(label).hint(hint).defaultValue(1).range(0, 10).displayRange(0, 10).increment(0.1).doubleType(DoubleType::Scale);
		};
		scale_ = slider("scale", "Scale", "Scales the color");
		const GroupParam group = params.addGroup("componentScales").label("Components").hint("A scale for each channel");
		perChannel_ = params.addBoolean("scaleComponents").label("Scale Components").hint("Applies the scale of each channel").defaultValue(true).parent(group);
		channels_[0] = slider("scaleR", "Red", "Scales the red channel").parent(group);
		channels_[1] = slider("scaleG", "Green", "Scales the green channel").parent(group);
		channels_[2] = slider("scaleB", "Blue", "Scales the blue channel").parent(group);
		channels_[3] = slider("scaleA", "Alpha", "Scales the alpha channel").parent(group);
		std::vector<VisibilityRule> rules;
		PageBuilder page = params.addPage("Controls");
		page.child(scale_).child(perChannel_);
		for (const DoubleParam& channel : channels_) {
			rules.push_back({channel.name, "", "scaleComponents"});
			page.child(channel);
		}
		context.add<Visibility>(rules);
	}

	void computeValues(const KernelProgram& program, const RenderSnapshot& snapshot, KernelValueMap& values) const override
	{
		setKernelValue(values, program.metadata, "factors", Value(factors(snapshot)));
	}

private:
	/*! The first slider scales the color. The alpha has only its own. */
	RGBA factors(const RenderSnapshot& snapshot) const
	{
		const double all = scale_.in(snapshot, 1);
		RGBA out{all, all, all, 1};
		if (perChannel_.in(snapshot, true)) {
			out.r *= channels_[0].in(snapshot, 1);
			out.g *= channels_[1].in(snapshot, 1);
			out.b *= channels_[2].in(snapshot, 1);
			out.a = channels_[3].in(snapshot, 1);
		}
		return out;
	}
	static const KernelPrograms& programs()
	{
		static const KernelPrograms kernels({kernelRecordFor(OFXGRIP_KERNEL(ScaleKernel))});
		return kernels;
	}

	DoubleParam scale_;
	BooleanParam perChannel_;
	std::array<DoubleParam, 4> channels_;
};

void registerEffects()
{
	registerEffect<Gain>({.identifier = "com.belisoful.ofxgrip.examples.resolve.gain"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
