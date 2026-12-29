// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Snow: particles that fall in front of the source, in three dimensions.
//
// Shows `SpaceImageEffect`. The base adds a camera and lights, draws the source as a plane at the
// origin, and draws the particles on the CPU, Metal, CUDA, or OpenCL. The snow is the same for a frame in
// any render order, because it follows from the setup and the time alone.
#include <ofxgrip/ofx/archetypes/SpaceImageEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

#include <vector>

using namespace ofxgrip;

namespace {

class Snow final : public SpaceImageEffect {
protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Snow";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override
	{
		flakes_ = context.params().addDouble("flakes").label("Flakes per Second").defaultValue(60).range(0, 2000).displayRange(0, 400);
		size_ = context.params().addDouble("size").label("Size").defaultValue(0.02).range(0, 1).displayRange(0, 0.1).increment(0.001).digits(3);
		speed_ = context.params().addDouble("speed").label("Speed").defaultValue(0.4).range(0, 10).displayRange(0, 2);
		seed_ = context.params().addInteger("seed").label("Seed").range(0, 100000).displayRange(0, 100);
	}
	Error particles(const RenderFrame& frame, const SceneSnapshot&, std::vector<ParticleSprite>& out) override
	{
		const RenderSnapshot& snapshot = frame.snapshot;
		ParticleSetup setup;
		// The snow already falls at the first frame.
		setup.startTime = -4;
		ParticleConfiguration& snow = setup.configuration;
		snow.birthRate = static_cast<float>(flakes_.in(snapshot));
		snow.lifeSpan = 4;
		snow.velocity = static_cast<float>(speed_.in(snapshot));
		snow.velocityVariation = snow.velocity * 0.2f;
		snow.emittingDirection = {0, -1, 0};
		snow.emitterExtent = {1.2f, 0, 0.4f};
		snow.size = static_cast<float>(size_.in(snapshot));
		snow.sizeVariation = snow.size * 0.5f;
		snow.shape = ParticleShape::Soft;
		snow.seed = static_cast<std::uint32_t>(seed_.in(snapshot));
		stage().emitter().appendSpritesAt(setup, SpaceStage::seconds(snapshot), Float4x4::translation({0, 0.7f, 0.5f}), out);
		return Error::none();
	}

private:
	DoubleParam flakes_;
	DoubleParam size_;
	DoubleParam speed_;
	IntegerParam seed_;
};

void registerEffects()
{
	registerEffect<Snow>({.identifier = "com.belisoful.ofxgrip.examples.snow"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
