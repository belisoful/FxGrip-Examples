// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Trail: averages the frames a shutter sees, in the channels the user picks.
//
// Shows two blocks. `Shutter` adds the controls, names the frames to the host, and gives the effect the
// times to draw. `ChannelSelect` puts the source back in the channels that are off.
#include <ofxgrip/ofx/archetypes/FilterEffect.hpp>
#include <ofxgrip/ofx/components/ChannelSelect.hpp>
#include <ofxgrip/ofx/components/Shutter.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

#include "Pixels.hpp"

#include <cmath>
#include <vector>

using namespace ofxgrip;

namespace {

class Trail final : public FilterEffect {
protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Trail";
		effect.grouping = "OfxGrip Examples/Features";
	}
	void declare(ContextDescriptor& context) override
	{
		shutter_ = &context.add<Shutter>(ShutterOptions{.defaultShutter = 4, .defaultSamples = 4, .clips = {kClipSource}});
		context.add<ChannelSelect>();
	}
	Error filter(RenderFrame& frame, const InputImage&) override
	{
		std::vector<ImageView> images;
		for (const Time time : shutter_->times(frame.snapshot, frame.args.time)) {
			if (const InputImage* image = frame.inputAt(kClipSource, std::round(time)); image != nullptr && image->connected) {
				images.push_back(image->view);
			}
		}
		if (images.empty()) {
			return Error::make(ErrorCode::HostCall, "The host gave no frame of the source");
		}
		return examples::draw(frame, [&](int x, int y) {
			examples::Pixel sum{};
			for (const ImageView& image : images) {
				const examples::Pixel in = examples::read(image, x, y);
				for (std::size_t c = 0; c < 4; ++c) {
					sum[c] += in[c] / static_cast<float>(images.size());
				}
			}
			return sum;
		});
	}

private:
	Shutter* shutter_{nullptr};
};

void registerEffects()
{
	registerEffect<Trail>({.identifier = "com.belisoful.ofxgrip.examples.trail"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
