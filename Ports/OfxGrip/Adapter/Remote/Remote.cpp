// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Remote: a tint that a companion app sets while the host runs.
//
// Shows three parts of the FxGrip adapter that a manifest property turns on:
// - `channel`: the instance reads presets from a folder it shares with a companion.
// - `googleanalytics`: telemetry. The plug-in brings the sink, and nothing leaves the computer here.
// - `regression`: the log lists mistakes in the manifest. It belongs in a debug build.
#include <ofxgrip/adapters/fxgrip/Effect.hpp>
#include <ofxgrip/adapters/fxgrip/Plugin.hpp>
#include <ofxgrip/adapters/fxgrip/Telemetry.hpp>

#include "Pixels.hpp"

namespace {

using namespace ofxgrip;
using namespace ofxgrip::fxgrip;

enum : ParameterId {
	kTint = 1,
	kLink,
};

EffectManifest manifest()
{
	EffectManifest m;
	m.identity.ofxId = "com.belisoful.ofxgrip.examples.remote";
	m.identity.uuid = "5B0B1E52-64C1-4C39-9B62-7C4C7F0A2D11";
	m.identity.name = "Remote";
	m.identity.grouping = "OfxGrip Examples/Features";
	m.version = Version{1, 0, 0};
	m.capabilities.depths = {BitDepth::UInt8, BitDepth::UInt16, BitDepth::Half, BitDepth::Float};
	m.parameters.push_back(ParameterSpec::rgbParam(kTint, "tint", "Tint", {1, 1, 1}).withHint("The companion sets it."));
	ParameterSpec link = ParameterSpec::stringParam(kLink, "link", "Companion", "").withHint("Whether a companion runs.");
	link.type = ParameterType::Status;
	m.parameters.push_back(link);
	m.properties["channel"] = Value(true);
	m.properties["channelStatus"] = Value("link");
	m.properties["googleanalytics"] = Value("example");
	m.properties["regression"] = Value(true);
	return m;
}

/*! Writes each event to the plug-in's log. A product sends it to its server, once the user agreed. */
class LogSink final : public TelemetrySink {
public:
	explicit LogSink(LogService& log) : log_(log) {}
	void log(std::string_view id, std::string_view event, const std::map<std::string, Value>&) override { log_.info("Telemetry for " + std::string(id) + ": " + std::string(event)); }

private:
	LogService& log_;
};

class Remote final : public Effect {
public:
	Error render(RenderContext& context) override
	{
		const InputImage* source = context.source();
		if (source == nullptr || !source->connected) {
			context.output.clear();
			return Error::none();
		}
		const RGB tint = context.snapshot.rgb(kTint);
		return examples::draw(context, [&](int x, int y) {
			const examples::Pixel in = examples::read(source->view, x, y);
			return examples::Pixel{in[0] * static_cast<float>(tint.r), in[1] * static_cast<float>(tint.g), in[2] * static_cast<float>(tint.b), in[3]};
		});
	}
};

class RemoteFactory final : public EffectFactory {
public:
	const EffectManifest& manifest() const override { return manifest_; }
	std::unique_ptr<Effect> create() override { return std::make_unique<Remote>(); }
	void onLoad(const HostProfile&, LogService& log) override { TelemetrySinks::set(std::make_shared<LogSink>(log)); }
	void onUnload() override { TelemetrySinks::set(nullptr); }

private:
	EffectManifest manifest_{::manifest()};
};

void registerPlugins()
{
	PluginRegistry::instance().registerFactory(std::make_unique<RemoteFactory>());
}

}  // namespace

OFXGRIP_BUNDLE(registerPlugins)
