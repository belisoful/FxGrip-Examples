// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Models: three effects whose images an inference backend makes.
//
// - Soft Focus shows `InferenceImageEffect`: a model that changes the source.
// - Clouds shows `InferenceImageGenerator`: a model that makes an image from values.
// - Light Leak shows `InferenceSequenceEffect`: a model that makes a whole clip, once, in a file.
//
// The three backends here are small functions in place of a model, so the bundle needs no weights.
// A product sets `InferKitBackend` or a backend of its own. The effects do not change with it.
#include <ofxgrip/core/Inference.hpp>
#include <ofxgrip/ofx/archetypes/InferenceImageEffect.hpp>
#include <ofxgrip/ofx/effect/Registration.hpp>

#include "Pixels.hpp"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <memory>
#include <string>
#include <vector>

using namespace ofxgrip;

namespace {

std::shared_ptr<ImageBuffer> makeImage(int width, int height)
{
	ImageDesc desc;
	desc.bounds = {0, 0, width, height};
	desc.regionOfDefinition = desc.bounds;
	desc.depth = BitDepth::Float;
	desc.components = Components::RGBA;
	return std::make_shared<ImageBuffer>(desc);
}

/*! A backend that is one function. */
class FunctionBackend final : public InferenceBackend {
public:
	using Function = Error (*)(const InferenceRequest& request, InferenceResult& result);
	FunctionBackend(std::string name, Function function) : name_(std::move(name)), function_(function) {}
	bool isReady() const noexcept override { return true; }
	std::string identifier() const override { return name_; }
	Error run(const InferenceRequest& request, InferenceResult& result) override { return function_(request, result); }

private:
	std::string name_;
	Function function_;
};

double number(const std::map<std::string, Value>& values, const char* key, double fallback)
{
	const auto found = values.find(key);
	return found != values.end() ? found->second.toDouble(fallback) : fallback;
}

double inputNumber(const InferenceRequest& request, const char* key, double fallback)
{
	const auto found = request.inputs.find(key);
	return found != request.inputs.end() ? found->second.value.toDouble(fallback) : fallback;
}

// ---- Soft Focus ---------------------------------------------------------------------------------

/*! Averages each pixel with the ones around it, along the rows and then the columns. */
Error soften(const InferenceRequest& request, InferenceResult& result)
{
	const auto image = request.inputs.find("image");
	if (image == request.inputs.end() || !image->second.isImage()) {
		return Error::make(ErrorCode::NotFound, "Soft Focus needs an image");
	}
	const int radius = std::max(static_cast<int>(std::lround(number(request.parameters, "radius", 0))), 0);
	ImageView from = image->second.image->view();
	const RectI bounds = from.desc.bounds;
	std::shared_ptr<ImageBuffer> kept;
	for (const bool rows : {true, false}) {
		ImageDesc desc = from.desc;
		desc.depth = BitDepth::Float;
		auto out = std::make_shared<ImageBuffer>(desc);
		for (int y = bounds.y1; y < bounds.y2; ++y) {
			for (int x = bounds.x1; x < bounds.x2; ++x) {
				examples::Pixel sum{};
				for (int d = -radius; d <= radius; ++d) {
					const int sx = rows ? std::clamp(x + d, bounds.x1, bounds.x2 - 1) : x;
					const int sy = rows ? y : std::clamp(y + d, bounds.y1, bounds.y2 - 1);
					const examples::Pixel in = examples::read(from, sx, sy);
					for (std::size_t c = 0; c < sum.size(); ++c) {
						sum[c] += in[c] / static_cast<float>(2 * radius + 1);
					}
				}
				examples::write(out->view(), x, y, sum);
			}
		}
		kept = out;
		from = kept->view();
	}
	result.outputs["image"] = InferenceItem(InferenceImage(std::move(kept)));
	return Error::none();
}

class SoftFocus final : public InferenceImageEffect {
public:
	std::map<std::string, Value> modelParameters(const RenderSnapshot& snapshot) const override
	{
		// The model reads pixels, so a proxy render gets a smaller radius.
		return {{"radius", Value(radius_.in(snapshot) * snapshot.info().renderScale.x)}};
	}

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Soft Focus";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override { radius_ = context.params().addDouble("radius").label("Radius").defaultValue(8).range(0, 100).displayRange(0, 50); }
	Error created() override
	{
		pass().setBackend(std::make_shared<FunctionBackend>("example.soften", &soften));
		return Error::none();
	}

private:
	DoubleParam radius_;
};

// ---- Clouds ---------------------------------------------------------------------------------------

/*! A value from 0 to 1 that depends on a lattice point and a seed alone. */
double lattice(int x, int y, std::uint32_t seed)
{
	std::uint32_t h = seed * 374761393u + static_cast<std::uint32_t>(x) * 668265263u + static_cast<std::uint32_t>(y) * 2246822519u;
	h = (h ^ (h >> 13)) * 1274126177u;
	return static_cast<double>(h ^ (h >> 16)) / 4294967295.0;
}

double smoothNoise(double x, double y, std::uint32_t seed)
{
	const int ix = static_cast<int>(std::floor(x));
	const int iy = static_cast<int>(std::floor(y));
	const auto ease = [](double t) { return t * t * (3 - 2 * t); };
	const double tx = ease(x - ix);
	const double ty = ease(y - iy);
	const double low = std::lerp(lattice(ix, iy, seed), lattice(ix + 1, iy, seed), tx);
	const double high = std::lerp(lattice(ix, iy + 1, seed), lattice(ix + 1, iy + 1, seed), tx);
	return std::lerp(low, high, ty);
}

Error makeClouds(const InferenceRequest& request, InferenceResult& result)
{
	constexpr int kWidth = 256;
	constexpr int kHeight = 144;
	const auto seed = static_cast<std::uint32_t>(inputNumber(request, "seed", 0));
	const double detail = inputNumber(request, "detail", 6);
	auto out = makeImage(kWidth, kHeight);
	for (int y = 0; y < kHeight; ++y) {
		for (int x = 0; x < kWidth; ++x) {
			double value = 0;
			double weight = 0.5;
			double scale = detail / kHeight;
			for (std::uint32_t octave = 0; octave < 4; ++octave) {
				value += smoothNoise(x * scale, y * scale, seed + octave) * weight;
				weight /= 2;
				scale *= 2;
			}
			const float gray = static_cast<float>(value);
			examples::write(out->view(), x, y, {gray, gray, gray, 1});
		}
	}
	result.outputs["image"] = InferenceItem(InferenceImage(std::move(out)));
	return Error::none();
}

class Clouds final : public InferenceImageGenerator {
protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Clouds";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override
	{
		seed_ = context.params().addInteger("seed").label("Seed").range(0, 100000).displayRange(0, 100);
		detail_ = context.params().addDouble("detail").label("Detail").defaultValue(6).range(1, 64).displayRange(1, 20);
	}
	Error created() override
	{
		pass().setBackend(std::make_shared<FunctionBackend>("example.clouds", &makeClouds));
		return Error::none();
	}
	std::map<std::string, InferenceItem> modelInputs(const RenderSnapshot& snapshot) const override
	{
		return {{"seed", InferenceItem(Value(static_cast<double>(seed_.in(snapshot))))}, {"detail", InferenceItem(Value(detail_.in(snapshot)))}};
	}

private:
	IntegerParam seed_;
	DoubleParam detail_;
};

// ---- Light Leak -----------------------------------------------------------------------------------

/*! The clip file: `kFrames` images of 32-bit float RGBA, one after the other. */
constexpr int kLeakWidth = 64;
constexpr int kLeakHeight = 36;
constexpr int kLeakFrames = 48;
constexpr std::streamsize kLeakFrameBytes = static_cast<std::streamsize>(sizeof(float)) * 4 * kLeakWidth * kLeakHeight;

/*! Writes a warm glow that crosses the frame. */
Error makeLeak(const InferenceRequest& request, InferenceResult& result)
{
	const auto path = request.inputs.find("path");
	if (path == request.inputs.end() || !path->second.value.is<std::string>()) {
		return Error::make(ErrorCode::NotFound, "Light Leak needs a path");
	}
	const std::string name = path->second.value.as<std::string>();
	std::ofstream file(std::filesystem::path(name), std::ios::binary | std::ios::trunc);
	for (int frame = 0; frame < kLeakFrames; ++frame) {
		const double center = static_cast<double>(frame) / (kLeakFrames - 1);
		std::vector<float> pixels;
		pixels.reserve(std::size_t{4} * kLeakWidth * kLeakHeight);
		for (int y = 0; y < kLeakHeight; ++y) {
			for (int x = 0; x < kLeakWidth; ++x) {
				const double d = (x + 0.5) / kLeakWidth - center;
				const float glow = static_cast<float>(std::exp(-d * d * 24));
				pixels.insert(pixels.end(), {glow, glow * 0.45f, glow * 0.1f, 1});
			}
		}
		file.write(reinterpret_cast<const char*>(pixels.data()), kLeakFrameBytes);
	}
	file.close();
	if (!file) {
		return Error::make(ErrorCode::Render, "The clip could not be written").with("path", name);
	}
	result.outputs["video"] = InferenceItem(Value(name));
	return Error::none();
}

class LightLeak final : public InferenceSequenceEffect {
public:
	~LightLeak() override { cancel(); }

protected:
	void configure(EffectDescriptor& effect) override
	{
		effect.label = "Light Leak";
		effect.grouping = "OfxGrip Examples";
	}
	void declare(ContextDescriptor& context) override { make_ = context.params().addPushButton("make").label("Make Clip"); }
	Error created() override
	{
		setBackend(std::make_shared<FunctionBackend>("example.leak", &makeLeak));
		return Error::none();
	}
	Error changed(const InstanceChangedArgs& change) override
	{
		if (change.name == make_.name) {
			begin(change.time);
		}
		return Error::none();
	}
	std::map<std::string, InferenceItem> clipInputs(Time) override
	{
		return {{"path", InferenceItem(Value((host().paths().cacheDirectory() / "LightLeak.raw").string()))}};
	}
	/*! Adds a frame of the clip to the source. The clip repeats. */
	Error renderClip(RenderFrame& frame, const std::filesystem::path& path, const RectI&) override
	{
		const auto time = static_cast<int>(std::floor(frame.args.time));
		const int index = ((time % kLeakFrames) + kLeakFrames) % kLeakFrames;
		auto leak = makeImage(kLeakWidth, kLeakHeight);
		std::vector<float> pixels(std::size_t{4} * kLeakWidth * kLeakHeight);
		std::ifstream file(path, std::ios::binary);
		file.seekg(index * kLeakFrameBytes);
		if (!file.read(reinterpret_cast<char*>(pixels.data()), kLeakFrameBytes)) {
			return Error::make(ErrorCode::Render, "The clip has no such frame").with("path", path.string());
		}
		std::size_t at = 0;
		for (int y = 0; y < kLeakHeight; ++y) {
			for (int x = 0; x < kLeakWidth; ++x, at += 4) {
				examples::write(leak->view(), x, y, {pixels[at], pixels[at + 1], pixels[at + 2], pixels[at + 3]});
			}
		}
		const RectI bounds = frame.output.desc.bounds;
		const ImageView from = leak->view();
		const ImageView source = frame.source()->view;
		return examples::draw(frame, [&](int x, int y) {
			const int lx = (x - bounds.x1) * kLeakWidth / std::max(bounds.x2 - bounds.x1, 1);
			const int ly = (y - bounds.y1) * kLeakHeight / std::max(bounds.y2 - bounds.y1, 1);
			const examples::Pixel light = examples::read(from, lx, ly);
			const examples::Pixel in = examples::read(source, x, y);
			return examples::Pixel{in[0] + light[0] * in[3], in[1] + light[1] * in[3], in[2] + light[2] * in[3], in[3]};
		});
	}

private:
	ButtonParam make_;
};

void registerEffects()
{
	registerEffect<SoftFocus>({.identifier = "com.belisoful.ofxgrip.examples.softfocus"});
	registerEffect<Clouds>({.identifier = "com.belisoful.ofxgrip.examples.clouds"});
	registerEffect<LightLeak>({.identifier = "com.belisoful.ofxgrip.examples.lightleak"});
}

}  // namespace

OFXGRIP_BUNDLE(registerEffects)
