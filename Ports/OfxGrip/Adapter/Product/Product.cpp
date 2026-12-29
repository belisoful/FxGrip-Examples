// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Product: what a plug-in for sale has around its picture.
//
// Shows four features a native effect adds in `declare`:
// - `Licensing`: a trial, after which the frames carry a watermark.
// - `Versioning`: a project saved by version 1 keeps its look.
// - `About`: a menu with a link and a text.
// - `Debug`: a menu that shows the hidden controls. A product leaves it out of its release build.
#include <ofxgrip/ofx/archetypes/FilterEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>
#include <ofxgrip/ofx/features/About.hpp>
#include <ofxgrip/ofx/features/Debug.hpp>
#include <ofxgrip/ofx/features/Licensing.hpp>
#include <ofxgrip/ofx/features/Versioning.hpp>

#include "Pixels.hpp"

#include <algorithm>
#include <cmath>
#include <set>
#include <vector>

using namespace ofxgrip;

namespace {

constexpr const char* kIdentifier = "com.belisoful.ofxgrip.examples.product";
constexpr Version kVersion{2, 0, 0};

class Product final : public FilterEffect {
protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Product";
		effect.grouping = "OfxGrip Examples/Features";
	}
	void declare(ContextDescriptor& context) override
	{
		gain_ = context.params().addDouble("gain").label("Gain").defaultValue(1).range(0, 100).displayRange(0, 4);
		clips_ = context.params().addBoolean("clip").label("Clip to White").hint("Version 1 always did.").defaultValue(false);
		// Version 1 had the gain under this name. The parameter stays, so that a host reads its value.
		context.params().addDouble("brightness").label("Gain (Version 1)").defaultValue(1).secret();

		context.add<Versioning>(StoredVersion{2, kVersion}, std::vector<SchemaRenames>{{1, {{"brightness", "gain"}}}},
		                        [this](unsigned from, unsigned, Version) { return from < 2 ? params().set(clips_, true) : Error::none(); });

		LicensingSpec license;
		license.provider = "trial";
		license.settings["days"] = Value(14);
		context.add<Licensing>(license, LicensedProduct{kIdentifier, "Product", kVersion});

		AboutMenu about;
		about.mainText = "Product 2.0";
		about.entries.push_back({.label = "Website", .url = "https://example.com/product"});
		about.entries.push_back({.kind = AboutEntry::Kind::Dialog, .label = "Credits", .dialogText = "Made with OfxGrip."});
		context.add<About>(about);
		context.add<Debug>(std::set<std::string>{}, true);
	}
	Error filter(RenderFrame& frame, const InputImage& source) override
	{
		const float gain = static_cast<float>(gain_.in(frame.snapshot));
		const float most = clips_.in(frame.snapshot) ? 1.0f : INFINITY;
		return examples::draw(frame, [&](int x, int y) {
			const examples::Pixel in = examples::read(source.view, x, y);
			return examples::Pixel{std::min(in[0] * gain, most), std::min(in[1] * gain, most), std::min(in[2] * gain, most), in[3]};
		});
	}

private:
	DoubleParam gain_;
	BooleanParam clips_;
};

void registerEffects()
{
	// A host finds the plug-in of a project by its major version, so the bundle still offers version 1.
	registerEffect<Product>({.identifier = kIdentifier, .major = kVersion.major, .minor = kVersion.minor, .deprecatedMajors = {1}});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
