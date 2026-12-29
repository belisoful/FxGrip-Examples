// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Cutout: keeps the part of its source inside a path the user draws in the viewer.
//
// Shows a path parameter and `PathPart`. A click on the outline adds a point, a double click makes a
// corner smooth, and the Delete key removes the selected point.
#include <ofxgrip/adapters/fxgrip/Effect.hpp>
#include <ofxgrip/adapters/fxgrip/Plugin.hpp>
#include <ofxgrip/core/OverlayPath.hpp>
#include <ofxgrip/core/Path.hpp>

#include "Pixels.hpp"

#include <vector>

namespace {

using namespace ofxgrip;
using namespace ofxgrip::fxgrip;

constexpr ParameterId kPath = 1;

EffectManifest manifest()
{
	EffectManifest m;
	m.identity.ofxId = "com.belisoful.ofxgrip.examples.cutout";
	m.identity.uuid = "5B0B1E52-64C1-4C39-9B62-7C4C7F0A2D0F";
	m.identity.name = "Cutout";
	m.identity.grouping = "OfxGrip Examples/Features";
	m.version = Version{1, 0, 0};
	m.capabilities.depths = {BitDepth::UInt8, BitDepth::UInt16, BitDepth::Half, BitDepth::Float};
	const std::vector<Point2D> corners{{100, 100}, {500, 100}, {500, 400}, {100, 400}};
	m.parameters.push_back(ParameterSpec::pathParam(kPath, "path", "Path", PathData::fromLocations(corners, true).toText()));
	m.properties["overlay"] = Value(true);
	return m;
}

/*! Whether a point is inside a closed outline, by the crossings to its right. */
bool inside(const std::vector<Point2D>& outline, double x, double y)
{
	bool in = false;
	for (std::size_t i = 1; i < outline.size(); ++i) {
		const Point2D& a = outline[i - 1];
		const Point2D& b = outline[i];
		if ((a.y > y) != (b.y > y) && x < a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x)) {
			in = !in;
		}
	}
	return in;
}

class Cutout final : public Effect {
public:
	Error render(RenderContext& context) override
	{
		const InputImage* source = context.source();
		if (source == nullptr || !source->connected) {
			context.output.clear();
			return Error::none();
		}
		PathData path;
		static_cast<void>(PathData::fromText(context.snapshot.string(kPath), path));
		std::vector<Point2D> outline = path.flattened();
		const Point2D scale = context.args.renderScale;
		for (Point2D& point : outline) {
			point = {point.x * scale.x, point.y * scale.y};
		}
		return examples::draw(context, [&](int x, int y) {
			// Four samples a pixel smooth the edge.
			float cover = 0;
			for (const auto& [dx, dy] : {Point2D{0.375, 0.125}, Point2D{0.875, 0.375}, Point2D{0.125, 0.625}, Point2D{0.625, 0.875}}) {
				cover += inside(outline, x + dx, y + dy) ? 0.25f : 0;
			}
			examples::Pixel pixel = examples::read(source->view, x, y);
			for (float& component : pixel) {
				component *= cover;
			}
			return pixel;
		});
	}
	std::unique_ptr<OverlayControl> createOverlay(OverlayParameters& parameters) override
	{
		auto control = std::make_unique<OverlayControl>(parameters);
		control->addPart(std::make_unique<PathPart>(1, kPath, kPathPartAll));
		return control;
	}
};

void registerPlugins()
{
	PluginRegistry::instance().registerFactory(std::make_unique<EffectFactoryFor<Cutout>>(manifest()));
}

}  // namespace

OFXGRIP_BUNDLE(registerPlugins)
