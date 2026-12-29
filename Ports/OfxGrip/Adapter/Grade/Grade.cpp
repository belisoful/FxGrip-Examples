// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Grade: levels and curves, edited in the plug-in's window, with presets.
//
// Shows what the FxGrip adapter has for a look:
// - The presets control. It lists the manifest's presets and the user's own, and saves new ones.
// - The preset browser. "Browse Presets..." shows the presets with their pictures in the plug-in's window.
// - A curves parameter that a kernel reads as a texture, and a histogram parameter.
// - `CurveSetEditor` and `HistogramEditor`, which OpenFX has no place for in a host's own controls.
#include <ofxgrip/adapters/fxgrip/KernelEffect.hpp>
#include <ofxgrip/adapters/fxgrip/Plugin.hpp>
#include <ofxgrip/adapters/fxgrip/WindowExtension.hpp>
#include <ofxgrip/core/CurveSetEditor.hpp>
#include <ofxgrip/core/Histogram.hpp>
#include <ofxgrip/core/HistogramEditor.hpp>

OFXGRIP_DECLARE_KERNEL(GradeKernel);

namespace {

using namespace ofxgrip;
using namespace ofxgrip::fxgrip;

enum : ParameterId {
	kCurves = 1,  // The kernel declares it.
	kPresets,
	kEditCurves,
	kLevels,
	kEditLevels,
};

const std::vector<CurveChannel>& channels()
{
	static const std::vector<CurveChannel> list{{"luma", "Luma"}, {"red", "Red"}, {"green", "Green"}, {"blue", "Blue"}};
	return list;
}

/*! A preset of curves. The bundle's `Presets/look` folder holds its picture. */
ManifestPreset look(const std::string& name, const std::string& category, const std::map<std::string, std::vector<Point2D>>& curves)
{
	CurveSet set;
	for (const auto& [channel, points] : curves) {
		set.setCurve(channel, CurveData(points, CurveRole::Remap, CurveDomain::Linear));
	}
	ManifestPreset preset;
	preset.name = name;
	preset.tag = "look";
	preset.category = category;
	preset.thumbnail = name + ".png";
	preset.values["curves"] = Value(set.toText());
	return preset;
}

EffectManifest manifest()
{
	EffectManifest m;
	m.identity.ofxId = "com.belisoful.ofxgrip.examples.grade";
	m.identity.uuid = "5B0B1E52-64C1-4C39-9B62-7C4C7F0A2D0E";
	m.identity.name = "Grade";
	m.identity.grouping = "OfxGrip Examples/Features";
	m.version = Version{1, 0, 0};
	m.capabilities.depths = {BitDepth::UInt8, BitDepth::UInt16, BitDepth::Half, BitDepth::Float};
	ParameterSpec presets = ParameterSpec::menuParam(kPresets, "presets", "Presets", {});
	presets.type = ParameterType::Presets;
	presets.tags = {"look"};
	presets.meta[kPresetBrowserMeta] = Value(true);
	m.parameters.push_back(presets);
	m.parameters.push_back(ParameterSpec::histogramParam(kLevels, "levels", "Levels").withTags({"look"}));
	m.parameters.push_back(ParameterSpec::buttonParam(kEditLevels, "editLevels", "Edit Levels", "editLevels"));
	m.parameters.push_back(ParameterSpec::buttonParam(kEditCurves, "editCurves", "Edit Curves", "editCurves"));
	// Faded lifts the dark parts and lowers the bright ones.
	m.presets.push_back(look("Faded", "Tone", {{"luma", {{0, 0.2}, {1, 0.8}}}}));
	m.presets.push_back(look("Contrast", "Tone", {{"luma", {{0, 0}, {0.25, 0.15}, {0.75, 0.85}, {1, 1}}}}));
	m.presets.push_back(look("Warm", "Color", {{"red", {{0, 0.1}, {1, 1}}}, {"blue", {{0, 0}, {1, 0.8}}}}));
	return m;
}

class Grade final : public KernelEffect {
public:
	void loadExtensions(ExtensionSystem& system) override
	{
		KernelEffect::loadExtensions(system);
		window_ = static_cast<WindowExtension*>(system.load(std::make_unique<WindowExtension>()));
	}
	Error onCreate() override
	{
		curves_ = std::make_shared<CurveSetEditor>(channels());
		curves_->onCommit = [this](const CurveSet& set) { write(kCurves, set.toText(), "Edit Curves"); };
		levels_ = std::make_shared<HistogramEditor>();
		levels_->onCommit = [this](const HistogramLevels& levels) { write(kLevels, levels.toText(), "Edit Levels"); };
		setClickAction("editCurves", [this](ParameterId, Time) { return show(curves_, curves_->preferredSize()); });
		setClickAction("editLevels", [this](ParameterId, Time) { return show(levels_, {320, 220}); });
		return KernelEffect::onCreate();
	}
	/*! An undo and a preset change what an open editor shows. */
	Error onInstanceChanged(const ChangeEvent& change) override
	{
		showValues();
		return KernelEffect::onInstanceChanged(change);
	}
	void onKernelValues(const KernelProgram& kernel, const RenderSnapshot& snapshot, KernelValueMap& values) override
	{
		HistogramLevels levels;
		static_cast<void>(HistogramLevels::fromText(snapshot.string(kLevels), levels));
		const auto set = [&](const char* key, double ChannelLevels::*field) {
			const auto of = [&](HistogramChannel channel) { return levels.channel(channel).*field; };
			setKernelValue(values, kernel.metadata, key, Value(RGBA{of(HistogramChannel::Red), of(HistogramChannel::Green), of(HistogramChannel::Blue), of(HistogramChannel::Alpha)}));
		};
		set("blackIn", &ChannelLevels::blackIn);
		set("whiteIn", &ChannelLevels::whiteIn);
		set("gamma", &ChannelLevels::gamma);
		set("blackOut", &ChannelLevels::blackOut);
		set("whiteOut", &ChannelLevels::whiteOut);
		// The RGB channel follows the colors' own channels.
		const ChannelLevels& shared = levels.channel(HistogramChannel::RGB);
		setKernelValue(values, kernel.metadata, "sharedIn", Value(RGBA{shared.blackIn, shared.whiteIn, shared.gamma, 0}));
		setKernelValue(values, kernel.metadata, "sharedOut", Value(RGBA{shared.blackOut, shared.whiteOut, 0, 0}));
	}

private:
	/*! The window writes outside any action, so it holds an edit open. The edit is one undo step. */
	void write(ParameterId id, const std::string& text, const char* name)
	{
		const EditScope undo = edit(name);
		static_cast<void>(param(id)->setCurrent(Value(text)));
	}
	void showValues()
	{
		CurveSet set;
		static_cast<void>(CurveSet::fromText(param(kCurves)->current().toText(), set));
		curves_->setCurves(set);
		HistogramLevels levels;
		static_cast<void>(HistogramLevels::fromText(param(kLevels)->current().toText(), levels));
		levels_->setLevels(levels);
	}
	Error show(const std::shared_ptr<ViewContent>& editor, WindowSize size)
	{
		showValues();
		window_->setContentView(makeContentView(editor, size));
		return window_->present(size, {size.width * 3, size.height * 2});
	}

	WindowExtension* window_{nullptr};
	std::shared_ptr<CurveSetEditor> curves_;
	std::shared_ptr<HistogramEditor> levels_;
};

void registerPlugins()
{
	PluginRegistry::instance().registerFactory(std::make_unique<KernelEffectFactoryFor<Grade>>(manifest(), std::vector<KernelRecord>{kernelRecordFor(OFXGRIP_KERNEL(GradeKernel))}));
}

}  // namespace

OFXGRIP_BUNDLE(registerPlugins)
