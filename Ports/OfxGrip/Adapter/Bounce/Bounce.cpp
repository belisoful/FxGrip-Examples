// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Bounce: a square that falls and bounces in front of the source.
//
// Shows `PhysicsBake`. A step of a simulation needs every step before it, and a host renders frames in
// any order. The effect keeps the steps it has simulated, and the bake saves them in the project.
#include <ofxgrip/ofx/archetypes/SpaceImageEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>
#include <ofxgrip/ofx/features/PhysicsBake.hpp>

#include <bit>
#include <cmath>
#include <cstdint>
#include <string>
#include <vector>

using namespace ofxgrip;

namespace {

constexpr float kFloor = -0.4f;
constexpr float kSize = 0.2f;

class Bounce final : public SpaceImageEffect {
protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Bounce";
		effect.grouping = "OfxGrip Examples/Features";
	}
	void declare(ContextDescriptor& context) override
	{
		// One simulation serves every frame, so its settings have one value for the whole clip.
		gravity_ = context.params().addDouble("gravity").label("Gravity").defaultValue(2).range(0, 100).displayRange(0, 10).animates(false);
		bounce_ = context.params().addDouble("bounce").label("Bounce").defaultValue(0.8).range(0, 1).animates(false);
		color_ = context.params().addRGB("color").label("Color").defaultValue({1, 0.5, 0});
		bake_ = &context.add<PhysicsBake>();
	}
	Error particles(const RenderFrame& frame, const SceneSnapshot&, std::vector<ParticleSprite>& out) override
	{
		const RenderSnapshot& snapshot = frame.snapshot;
		const float height = heightAt(std::max(0L, std::lround(snapshot.info().time)), snapshot);
		const RGB color = color_.in(snapshot);
		out.push_back({{0, height, 0.1f}, kSize, 0, {static_cast<float>(color.r), static_cast<float>(color.g), static_cast<float>(color.b), 1}});
		return Error::none();
	}

private:
	/*! The square's height at a frame. Speed travels in the transform beside the place. */
	float heightAt(long step, const RenderSnapshot& snapshot) const
	{
		const float gravity = static_cast<float>(gravity_.in(snapshot));
		const float bounce = static_cast<float>(bounce_.in(snapshot));
		const float rate = snapshot.info().frameRate > 0 ? static_cast<float>(snapshot.info().frameRate) : 24.0f;
		SimulationStore& store = bake_->store();
		// The exact values name the simulation, so a step of an earlier one never shows.
		std::string simulation;
		for (const float value : {gravity, bounce, rate}) {
			simulation += std::to_string(std::bit_cast<std::uint32_t>(value)) + " ";
		}
		store.invalidateIfSignatureChanged(simulation);

		long known = step;
		std::optional<BodyTransforms> found = store.transformsAt(known, simulation);
		while (!found && known > 0) {
			found = store.transformsAt(--known, simulation);
		}
		Float3 state{0, 0.5f, 0};
		if (found && found->contains(kPlace) && found->contains(kSpeed)) {
			state = {0, found->at(kPlace).translationPart().y, found->at(kSpeed).translationPart().y};
		}
		for (long at = known + 1; at <= step; ++at) {
			state.z -= gravity / rate;
			state.y += state.z / rate;
			if (state.y - kSize / 2 < kFloor && state.z < 0) {
				state.y = kFloor + kSize / 2;
				state.z *= -bounce;
			}
			store.setTransforms(at, {{kPlace, Float4x4::translation({0, state.y, 0})}, {kSpeed, Float4x4::translation({0, state.z, 0})}}, simulation);
		}
		return state.y;
	}

	static constexpr const char* kPlace = "place";
	static constexpr const char* kSpeed = "speed";
	DoubleParam gravity_;
	DoubleParam bounce_;
	RGBParam color_;
	PhysicsBake* bake_{nullptr};
};

void registerEffects()
{
	registerEffect<Bounce>({.identifier = "com.belisoful.ofxgrip.examples.bounce"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
