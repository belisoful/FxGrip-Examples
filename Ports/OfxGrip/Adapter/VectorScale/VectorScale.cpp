// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Vector Scale: scales the motion and the disparity of its source, for an image that was resized.
//
// Shows `MultiPlaneEffect`, for hosts with planes such as Nuke. `filter` runs once for each plane, and
// `frame.plane` names it. The host copies the planes `planes` leaves out. On a host without planes the
// effect leaves the color as it is.
#include <ofxgrip/ofx/api/NukeExtensions.hpp>
#include <ofxgrip/ofx/archetypes/MultiPlaneEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

#include "Pixels.hpp"

#include <algorithm>
#include <cmath>

using namespace ofxgrip;

namespace {

class VectorScale final : public MultiPlaneEffect {
public:
	std::vector<std::string> planes(const RenderSnapshot& snapshot, const std::vector<std::string>& present) const override
	{
		std::vector<std::string> rendered = present;
		if (!showMotion_.in(snapshot)) {
			std::erase(rendered, std::string(nuke::kPlaneColour));
		}
		return rendered;
	}
	std::map<std::string, std::vector<std::string>> planesRead(const RenderSnapshot& snapshot) const override
	{
		if (!showMotion_.in(snapshot)) {
			return {};
		}
		return {{kClipSource, {nuke::kPlaneForwardMotion}}};
	}

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Vector Scale";
		effect.grouping = "OfxGrip Examples";
		effect.depths = {BitDepth::Float};
	}
	void declare(ContextDescriptor& context) override
	{
		scale_ = context.params().addDouble2D("scale").label("Scale").defaultValue({1, 1});
		showMotion_ = context.params().addBoolean("showMotion").label("Show Motion").hint("Shows the length of the scaled forward motion in place of the color, 1 for 100 pixels.");
	}
	Error filter(RenderFrame& frame, const InputImage& source) override
	{
		const Point2D scale = scale_.in(frame.snapshot, {1, 1});
		const float sx = static_cast<float>(scale.x);
		const float sy = static_cast<float>(scale.y);
		if (frame.plane != nuke::kPlaneColour) {
			return examples::draw(frame, [&](int x, int y) {
				examples::Pixel v = examples::read(source.view, x, y);
				v[0] *= sx;
				v[1] *= sy;
				return v;
			});
		}
		const InputImage* motion = showMotion_.in(frame.snapshot) ? frame.inputPlane(kClipSource, {.plane = nuke::kPlaneForwardMotion}) : nullptr;
		if (motion == nullptr) {
			return examples::draw(frame, [&](int x, int y) { return examples::read(source.view, x, y); });
		}
		return examples::draw(frame, [&](int x, int y) {
			const examples::Pixel v = examples::read(motion->view, x, y);
			const float length = std::hypot(v[0] * sx, v[1] * sy) / 100;
			return examples::Pixel{length, length, length, 1};
		});
	}

private:
	Double2DParam scale_;
	BooleanParam showMotion_;
};

void registerEffects()
{
	registerEffect<VectorScale>({.identifier = "com.belisoful.ofxgrip.examples.vectorscale"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
