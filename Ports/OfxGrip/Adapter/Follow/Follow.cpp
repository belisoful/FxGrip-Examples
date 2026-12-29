// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Follow: darkens everything but an object it follows.
//
// Shows object tracking. The user puts the region on the object in the viewer and clicks Track. The
// analysis pass keyframes the center of the light, which has the region's size. The window has the
// tracker's options. The Mac's Vision framework does the tracking. Windows and Linux need an engine
// (`setTrackerEngineFactory`).
#include <ofxgrip/adapters/fxgrip/Effect.hpp>
#include <ofxgrip/adapters/fxgrip/Plugin.hpp>
#include <ofxgrip/adapters/fxgrip/WindowExtension.hpp>
#include <ofxgrip/core/ObjectTrackerData.hpp>
#include <ofxgrip/core/Overlay.hpp>
#include <ofxgrip/core/TrackerOptionsEditor.hpp>

#include "Pixels.hpp"

#include <cmath>

namespace {

using namespace ofxgrip;
using namespace ofxgrip::fxgrip;

enum : ParameterId {
	kTracker = 1,
	kLowerLeft,
	kUpperRight,
	kCenter,
	kTrack,
	kOptions,
	kDarkness,
};

EffectManifest manifest()
{
	EffectManifest m;
	m.identity.ofxId = "com.belisoful.ofxgrip.examples.follow";
	m.identity.uuid = "5B0B1E52-64C1-4C39-9B62-7C4C7F0A2D10";
	m.identity.name = "Follow";
	m.identity.grouping = "OfxGrip Examples/Features";
	m.version = Version{1, 0, 0};
	m.capabilities.depths = {BitDepth::UInt8, BitDepth::UInt16, BitDepth::Half, BitDepth::Float};
	ObjectTrackerData tracker;
	tracker.lowerLeftParameter = kLowerLeft;
	tracker.upperRightParameter = kUpperRight;
	tracker.centerParameter = kCenter;
	m.parameters.push_back(ParameterSpec::trackerParam(kTracker, "tracker", "Tracker", tracker.toText()));
	m.parameters.push_back(ParameterSpec::pointParam(kLowerLeft, "lowerLeft", "Region Lower Left", {860, 440}));
	m.parameters.push_back(ParameterSpec::pointParam(kUpperRight, "upperRight", "Region Upper Right", {1060, 640}));
	m.parameters.push_back(ParameterSpec::pointParam(kCenter, "center", "Light Center", {960, 540}).withHint("Track keyframes it."));
	ParameterSpec track = ParameterSpec::buttonParam(kTrack, "track", "Track");
	track.type = ParameterType::Analyzer;
	m.parameters.push_back(track);
	m.parameters.push_back(ParameterSpec::buttonParam(kOptions, "options", "Tracker Options", "options"));
	m.parameters.push_back(ParameterSpec::percentParam(kDarkness, "darkness", "Darkness", 0.75));
	m.properties["overlay"] = Value(true);
	return m;
}

class Follow final : public Effect {
public:
	void loadExtensions(ExtensionSystem& system) override { window_ = static_cast<WindowExtension*>(system.load(std::make_unique<WindowExtension>())); }
	Error onCreate() override
	{
		editor_ = std::make_shared<TrackerOptionsEditor>();
		editor_->onCommit = [this](const TrackerOptions& options) {
			ObjectTrackerData data = tracker();
			options.applyTo(data);
			// The window writes outside any action, so it holds an edit open. The edit is one undo step.
			const EditScope undo = edit("Tracker Options");
			static_cast<void>(param(kTracker)->setCurrent(Value(data.toText())));
		};
		setClickAction("options", [this](ParameterId, Time) {
			editor_->setData(tracker());
			window_->setContentView(makeContentView(editor_, TrackerOptionsEditor::kPreferredSize));
			return window_->present(TrackerOptionsEditor::kPreferredSize);
		});
		return Error::none();
	}
	/*! An analysis and an undo change what an open window shows. */
	Error onInstanceChanged(const ChangeEvent& change) override
	{
		editor_->setData(tracker());
		return Effect::onInstanceChanged(change);
	}
	Error render(RenderContext& context) override
	{
		const InputImage* source = context.source();
		if (source == nullptr || !source->connected) {
			context.output.clear();
			return Error::none();
		}
		const Point2D scale = context.args.renderScale;
		const Point2D low = context.snapshot.point(kLowerLeft);
		const Point2D high = context.snapshot.point(kUpperRight);
		const Point2D center = context.snapshot.point(kCenter);
		const Point2D reach{std::abs(high.x - low.x) / 2, std::abs(high.y - low.y) / 2};
		const float outside = 1 - static_cast<float>(context.snapshot.number(kDarkness, 0));
		return examples::draw(context, [&](int x, int y) {
			const Point2D at{(x + 0.5) / scale.x, (y + 0.5) / scale.y};
			const bool in = std::abs(at.x - center.x) < reach.x && std::abs(at.y - center.y) < reach.y;
			examples::Pixel pixel = examples::read(source->view, x, y);
			for (std::size_t c = 0; c < 3; ++c) {
				pixel[c] *= in ? 1 : outside;
			}
			return pixel;
		});
	}
	std::unique_ptr<OverlayControl> createOverlay(OverlayParameters& parameters) override
	{
		auto control = std::make_unique<OverlayControl>(parameters);
		addTrackerRegionParts(*control, kLowerLeft, kUpperRight);
		return control;
	}

private:
	ObjectTrackerData tracker()
	{
		ObjectTrackerData data;
		static_cast<void>(ObjectTrackerData::fromText(param(kTracker)->current().toText(), data));
		return data;
	}

	WindowExtension* window_{nullptr};
	std::shared_ptr<TrackerOptionsEditor> editor_;
};

void registerPlugins()
{
	PluginRegistry::instance().registerFactory(std::make_unique<EffectFactoryFor<Follow>>(manifest()));
}

}  // namespace

OFXGRIP_BUNDLE(registerPlugins)
