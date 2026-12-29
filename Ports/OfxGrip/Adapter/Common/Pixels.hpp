// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Reads and writes CPU pixels as RGBA, for the examples that draw on the CPU.
#pragma once

#include <ofxgrip/ofx/effect/RenderFrame.hpp>

#include <array>
#include <cstddef>

namespace examples {

using Pixel = std::array<float, 4>;

/*! A pixel of an image, and zero outside of it. An RGB image has an alpha of 1. A one-channel image
    is an alpha. */
inline Pixel read(const ofxgrip::ImageView& image, int x, int y)
{
	const ofxgrip::RectI& bounds = image.desc.bounds;
	if (!image.valid() || x < bounds.x1 || x >= bounds.x2 || y < bounds.y1 || y >= bounds.y2) {
		return {};
	}
	Pixel pixel{0, 0, 0, image.desc.components == ofxgrip::Components::RGB ? 1.0f : 0.0f};
	if (image.desc.components == ofxgrip::Components::Alpha) {
		pixel[3] = ofxgrip::readComponent(image.pixel(x, y), image.desc.depth, 0);
		return pixel;
	}
	for (std::size_t c = 0; c < ofxgrip::componentCount(image.desc.components); ++c) {
		pixel[c] = ofxgrip::readComponent(image.pixel(x, y), image.desc.depth, c);
	}
	return pixel;
}

inline void write(const ofxgrip::ImageView& image, int x, int y, const Pixel& pixel)
{
	if (image.desc.components == ofxgrip::Components::Alpha) {
		ofxgrip::writeComponent(image.pixel(x, y), image.desc.depth, 0, pixel[3]);
		return;
	}
	for (std::size_t c = 0; c < ofxgrip::componentCount(image.desc.components); ++c) {
		ofxgrip::writeComponent(image.pixel(x, y), image.desc.depth, c, pixel[c]);
	}
}

/*! Writes `color(x, y)` to each pixel of the render window, on the host's threads. */
template <typename Color>
ofxgrip::Error draw(ofxgrip::RenderFrame& frame, const Color& color)
{
	return frame.forEachBand([&](const ofxgrip::RectI& band) {
		for (int y = band.y1; y < band.y2; ++y) {
			for (int x = band.x1; x < band.x2; ++x) {
				write(frame.output, x, y, color(x, y));
			}
		}
	});
}

}  // namespace examples
