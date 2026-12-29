// SPDX-License-Identifier: MIT
// Copyright © 2026 Belisoful
// Renders each OfxGrip example through the adapter, and compares the pixels with values computed here.
#import "FxGripOfxTestHost.h"

#include <ofxgrip/core/Curve.hpp>
#include <ofxgrip/core/Histogram.hpp>
#include <ofxgrip/core/ObjectTracker.hpp>
#include <ofxgrip/core/Path.hpp>

#include <algorithm>
#include <cmath>
#include <functional>
#include <vector>

namespace {

using Expected = std::function<simd_float4(double x, double y)>;

FxGripOfxTestHost *hostOf(NSString *example)
{
	Class effect = NSClassFromString([NSString stringWithFormat:@"FxGripOfx_com_belisoful_ofxgrip_examples_%@", example]);
	return effect == Nil ? nil : [FxGripOfxTestHost hostWithClass:effect];
}

simd_float4 (^flat(simd_float4 color))(double, double, double)
{
	return ^simd_float4(double, double, double) { return color; };
}

simd_float4 (^squares())(double, double, double)
{
	return ^simd_float4(double, double, double frame) { return simd_make_float4((float)(frame * frame), (float)(frame * frame), 0, 1); };
}

NSString *textOf(const std::string& text)
{
	return [NSString stringWithUTF8String:text.c_str()];
}

}  // namespace

@interface OfxGripExamplesTests : XCTestCase
@end

@implementation OfxGripExamplesTests

- (void)setUp
{
	self.continueAfterFailure = YES;
}

- (void)testTheRegistrarListsEveryExample
{
	FxGripDynamicRegistrar *registrar = [[FxGripDynamicRegistrar alloc] init];
	NSError *error = nil;
	NSArray<NSDictionary *> *groups = [registrar registeredPlugInGroupsWithError:&error];
	NSArray<NSDictionary *> *plugIns = [registrar registeredPlugInsWithError:&error];
	XCTAssertNil(error);
	NSMutableSet<NSString *> *uuids = [NSMutableSet new];
	NSInteger effects = 0;
	NSInteger overlays = 0;
	for (NSDictionary *plugIn in plugIns) {
		NSString *name = plugIn[kProPlugPlugIn_ClassNameProperty];
		if (![name hasPrefix:@"FxGripOfx_com_belisoful"]) {
			continue;
		}
		const BOOL overlay = [name hasSuffix:@"_Overlay"];
		(overlay ? overlays : effects)++;
		NSString *uuid = plugIn[kProPlugPlugIn_UuidProperty];
		XCTAssertNotNil([[NSUUID alloc] initWithUUIDString:uuid], @"%@", name);
		XCTAssertFalse([uuids containsObject:uuid], @"%@", name);
		[uuids addObject:uuid];
		XCTAssertEqualObjects([plugIn[kProPlugPlugIn_GroupUUIDProperty] uppercaseString], @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A01", @"%@", name);
	}
	XCTAssertEqual(effects, 24);
	XCTAssertEqual(overlays, 4);
	NSDictionary *group = [groups filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"uuid ==[c] %@", @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A01"]].firstObject;
	XCTAssertEqualObjects(group[@"groupName"], @"FxGrip Ports: OfxGrip Adapter");
	// Saved projects name an effect by its UUID.
	XCTAssertEqualObjects([hostOf(@"exposure_1").effect.class registeredPlugInInformation:(id)registrar][kProPlugPlugIn_UuidProperty], @"1187A6EF-398A-54B7-9B98-FB75E2CFE000");
	XCTAssertEqualObjects([hostOf(@"product_2").effect.class registeredPlugInInformation:(id)registrar][kProPlugPlugIn_UuidProperty], @"B0DD3DFD-6636-5742-9F50-C42E0B56804A");
}

- (FxGripTilePixels *)render:(FxGripOfxTestHost *)host frame:(double)frame
{
	NSError *error = nil;
	FxGripTilePixels *pixels = [host renderFrame:frame error:&error];
	XCTAssertNotNil(pixels, @"%@", error);
	XCTAssertEqualObjects(host.failures, @[]);
	XCTAssertEqual(host.callsInRender, 0);
	XCTAssertEqual(host.refusedWrites, 0);
	return pixels;
}

/*! Compares the pixels whose centers are at least `inset` image units inside the image. */
- (void)check:(FxGripOfxTestHost *)host frame:(double)frame inset:(double)inset accuracy:(float)accuracy equals:(const Expected&)expected
{
	FxGripTilePixels *pixels = [self render:host frame:frame];
	const FxRect output = host.output;
	float worst = 0;
	NSInteger compared = 0;
	NSString *where = @"";
	for (NSInteger y = output.bottom; y < output.top; y++) {
		for (NSInteger x = output.left; x < output.right; x++) {
			const double u = (x + 0.5) / host.scaleX - host.origin.x;
			const double v = (y + 0.5) / host.scaleY - host.origin.y;
			if (u < inset || v < inset || u > host.size.width - inset || v > host.size.height - inset) {
				continue;
			}
			compared++;
			const simd_float4 have = [pixels pixelAtX:x y:y];
			const simd_float4 want = expected(u, v);
			const float difference = simd_reduce_max(simd_abs(have - want));
			if (!(difference <= worst)) {
				worst = difference;
				where = [NSString stringWithFormat:@"at %g, %g: %g %g %g %g, expected %g %g %g %g", u, v, have.x, have.y, have.z, have.w, want.x, want.y, want.z, want.w];
			}
		}
	}
	XCTAssertGreaterThan(compared, 0);
	XCTAssertLessThanOrEqual(worst, accuracy, @"%@", where);
}

- (void)check:(FxGripOfxTestHost *)host frame:(double)frame equals:(const Expected&)expected
{
	[self check:host frame:frame inset:0 accuracy:2e-5f equals:expected];
}

- (void)press:(NSString *)button of:(FxGripOfxTestHost *)host
{
	[host click:button];
	[host settle];
}

- (void)pick:(NSString *)entry of:(NSString *)menu in:(FxGripOfxTestHost *)host
{
	const NSUInteger index = [[host parameterNamed:menu].entries indexOfObjectPassingTest:^BOOL(NSString *text, NSUInteger, BOOL *) { return [text hasPrefix:entry]; }];
	XCTAssertNotEqual(index, NSNotFound, @"%@ in %@", entry, [host parameterNamed:menu].entries);
	if (index != NSNotFound) {
		[host change:menu to:@(index)];
		[host settle];
	}
}

- (float)difference:(FxGripTilePixels *)a to:(FxGripTilePixels *)b in:(FxRect)rect
{
	float worst = 0;
	for (NSInteger y = rect.bottom; y < rect.top; y++) {
		for (NSInteger x = rect.left; x < rect.right; x++) {
			worst = std::max(worst, simd_reduce_max(simd_abs([a pixelAtX:x y:y] - [b pixelAtX:x y:y])));
		}
	}
	return worst;
}

#pragma mark - Native

- (void)testMoveShiftsByWholePixels
{
	FxGripOfxTestHost *host = hostOf(@"move_1");
	[host set:@"Translate X" to:@3];
	[host set:@"Translate Y" to:@(-2)];
	[self check:host frame:0 inset:0 accuracy:1e-4f equals:[&](double x, double y) { return x < 3 || y > 18 ? simd_float4{0, 0, 0, 0} : host.source(x - 3, y + 2, 0); }];
	host.tiles = 3;
	[self check:host frame:0 inset:0 accuracy:1e-4f equals:[&](double x, double y) { return x < 3 || y > 18 ? simd_float4{0, 0, 0, 0} : host.source(x - 3, y + 2, 0); }];
}

- (void)testMoveTurnsCounterclockwiseAndScalesAroundItsCenter
{
	FxGripOfxTestHost *host = hostOf(@"move_1");
	host.size = CGSizeMake(40, 40);
	[host set:@"Rotate" to:@(M_PI / 6)];
	[host set:@"Scale x" to:@2];
	[host set:@"Center" to:@[ @0.25, @0.5 ]];
	// The picture is linear, so every filter keeps it.
	const auto expected = [&](double x, double y) {
		const double dx = (x - 10) / 2;
		const double dy = (y - 20) / 2;
		const double c = std::cos(M_PI / 6);
		const double s = std::sin(M_PI / 6);
		return host.source(10 + c * dx + s * dy, 20 - s * dx + c * dy, 0);
	};
	[self check:host frame:0 inset:4 accuracy:1e-3f equals:expected];
	// The same picture at half the resolution.
	host.scaleX = host.scaleY = 0.5;
	[self check:host frame:0 inset:8 accuracy:1e-3f equals:expected];
}

- (void)testVectorScaleKeepsTheColorWithoutPlanes
{
	FxGripOfxTestHost *host = hostOf(@"vectorscale_1");
	[host set:@"Scale X" to:@2];
	[host set:@"Scale Y" to:@3];
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0); }];
	[host set:@"Show Motion" to:@YES];
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0); }];
}

- (void)testSpeedShowsAndBlendsTheFramesOfItsTime
{
	FxGripOfxTestHost *host = hostOf(@"speed_1");
	host.source = squares();
	[host set:@"Anchor Frame" to:@10];
	[host set:@"Speed" to:@2];
	[self check:host frame:13 equals:[](double, double) { return simd_float4{256, 256, 0, 1}; }];
	[host set:@"Speed" to:@1.5];
	// Frame 11 shows 11.5, and frame 13 shows 14.5.
	[self check:host frame:11 inset:0 accuracy:1e-3f equals:[](double, double) { return simd_float4{132.5f, 132.5f, 0, 1}; }];
	[self check:host frame:13 inset:0 accuracy:1e-3f equals:[](double, double) { return simd_float4{210.5f, 210.5f, 0, 1}; }];
	[host set:@"Speed" to:@1];
	[self check:host frame:11 equals:[](double, double) { return simd_float4{121, 121, 0, 1}; }];
}

- (void)testSoftFocusAveragesAroundEachPixel
{
	FxGripOfxTestHost *host = hostOf(@"softfocus_1");
	host.source = ^simd_float4(double x, double y, double) { return simd_make_float4((float)(std::sin(x) + 1), (float)(std::cos(x * y / 9) + 1), (float)(std::floor(x / 5)), 1); };
	[host set:@"Radius" to:@2];
	const auto blur = [&](int radius, double step) {
		return [&host, radius, step](double x, double y) {
			simd_float4 sum{};
			for (int dy = -radius; dy <= radius; ++dy) {
				for (int dx = -radius; dx <= radius; ++dx) {
					sum += host.source(std::clamp(x + dx * step, step / 2, 32 - step / 2), std::clamp(y + dy * step, step / 2, 20 - step / 2), 0);
				}
			}
			return sum / (float)((2 * radius + 1) * (2 * radius + 1));
		};
	};
	[self check:host frame:0 inset:0 accuracy:1e-4f equals:blur(2, 1)];
	// Half the pixels take half the radius.
	host.scaleX = host.scaleY = 0.5;
	[self check:host frame:0 inset:0 accuracy:1e-4f equals:blur(1, 2)];
}

- (void)testCloudsDrawTheModelsImage
{
	FxGripOfxTestHost *host = hostOf(@"clouds_1");
	host.size = CGSizeMake(256, 144);
	const auto clouds = [](std::uint32_t seed, double detail) {
		const auto point = [](std::int64_t x, std::int64_t y, std::uint32_t s) {
			std::uint32_t h = s * 374761393u + (std::uint32_t)x * 668265263u + (std::uint32_t)y * 2246822519u;
			h = (h ^ (h >> 13)) * 1274126177u;
			return (h ^ (h >> 16)) / 4294967295.0;
		};
		return [=](double px, double py) {
			double sum = 0;
			for (std::uint32_t octave = 0; octave < 4; ++octave) {
				const double scale = detail / 144 * (1 << octave);
				const double x = std::floor(px) * scale;
				const double y = std::floor(py) * scale;
				const double fx = x - std::floor(x);
				const double fy = y - std::floor(y);
				const double tx = fx * fx * (3 - 2 * fx);
				const double ty = fy * fy * (3 - 2 * fy);
				const auto at = [&](int i, int j) { return point((std::int64_t)std::floor(x) + i, (std::int64_t)std::floor(y) + j, seed + octave); };
				sum += ((at(0, 0) * (1 - tx) + at(1, 0) * tx) * (1 - ty) + (at(0, 1) * (1 - tx) + at(1, 1) * tx) * ty) / (2 << octave);
			}
			return simd_make_float4((float)sum, (float)sum, (float)sum, 1);
		};
	};
	[self check:host frame:0 inset:0 accuracy:1e-4f equals:clouds(0, 6)];
	[host set:@"Seed" to:@17];
	[host set:@"Detail" to:@9.5];
	[self check:host frame:0 inset:0 accuracy:1e-4f equals:clouds(17, 9.5)];
}

- (void)testLightLeakAddsTheClipItMade
{
	FxGripOfxTestHost *host = hostOf(@"lightleak_1");
	host.size = CGSizeMake(64, 36);
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0); }];
	[self press:@"Make Clip" of:host];
	const auto leak = [&](int frame) {
		return [&host, frame](double x, double y) {
			const double d = x / 64 - (frame % 48) / 47.0;
			const float glow = (float)std::exp(-d * d * 24);
			return host.source(x, y, 0) + simd_make_float4(glow, glow * 0.45f, glow * 0.1f, 0);
		};
	};
	// The model runs in the background.
	NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:20];
	BOOL made = NO;
	while (!made && limit.timeIntervalSinceNow > 0) {
		[NSThread sleepForTimeInterval:0.05];
		[host settle];
		made = simd_distance([[self render:host frame:7] pixelAtX:9 y:20], leak(7)(9.5, 20.5)) < 1e-3f;
	}
	XCTAssertTrue(made);
	[self check:host frame:7 inset:0 accuracy:1e-4f equals:leak(7)];
	[self check:host frame:60 inset:0 accuracy:1e-4f equals:leak(60)];
}

- (void)testRampBlendsFromTheBottomToTheTop
{
	FxGripOfxTestHost *host = hostOf(@"ramp_1");
	[host set:@"Bottom" to:@[ @1, @0.5, @0, @1 ]];
	[host set:@"Top" to:@[ @0, @0.5, @1, @0.5 ]];
	const auto expected = [](double, double y) {
		const float t = (float)(y / 20);
		const float alpha = 1 - 0.5f * t;
		return simd_make_float4((1 - t) * alpha, 0.5f * alpha, t * alpha, alpha);
	};
	[self check:host frame:0 equals:expected];
	host.tiles = 4;
	host.scaleX = host.scaleY = 0.5;
	[self check:host frame:0 equals:expected];
}

- (void)testRampFillsItsRectangle
{
	FxGripOfxTestHost *host = hostOf(@"ramp_1");
	[self pick:@"Rectangle" of:@"Extent" in:host];
	XCTAssertEqual([host parameterNamed:@"Lower Left"].flags & kFxParameterFlag_DISABLED, 0u);
	[host set:@"Lower Left" to:@[ @0.25, @0.2 ]];
	[host set:@"Upper Right" to:@[ @0.75, @0.7 ]];
	const auto expected = [](double x, double y) {
		const float t = (float)((y - 4) / 10);
		return x > 8 && x < 24 && y > 4 && y < 14 ? simd_make_float4(t, t, t, 1) : simd_float4{0, 0, 0, 0};
	};
	[self check:host frame:0 equals:expected];
	host.tiles = 5;
	[self check:host frame:0 equals:expected];
}

- (void)testSnowFallsTheSameInAnyOrder
{
	FxGripOfxTestHost *host = hostOf(@"snow_1");
	host.size = CGSizeMake(96, 96);
	host.source = flat(simd_make_float4(0, 0, 0.25f, 1));
	const auto lit = [&](FxGripTilePixels *pixels) {
		NSInteger count = 0;
		for (NSInteger y = 0; y < 96; y++) {
			for (NSInteger x = 0; x < 96; x++) {
				count += [pixels pixelAtX:x y:y].x > 0.05f ? 1 : 0;
			}
		}
		return count;
	};
	[host set:@"Flakes per Second" to:@0];
	[self check:host frame:10 inset:0 accuracy:1e-4f equals:[](double, double) { return simd_float4{0, 0, 0.25f, 1}; }];
	[host set:@"Flakes per Second" to:@60];
	FxGripTilePixels *late = [self render:host frame:40];
	FxGripTilePixels *early = [self render:host frame:3];
	XCTAssertGreaterThan(lit(late), 50);
	XCTAssertGreaterThan(lit(early), 50);
	XCTAssertGreaterThan([self difference:late to:early in:host.output], 0.1f);
	FxGripOfxTestHost *other = hostOf(@"snow_1");
	other.size = host.size;
	other.source = host.source;
	XCTAssertEqual([self difference:early to:[self render:other frame:3] in:host.output], 0);
	XCTAssertEqual([self difference:late to:[self render:other frame:40] in:host.output], 0);
	[other set:@"Seed" to:@5];
	XCTAssertGreaterThan([self difference:late to:[self render:other frame:40] in:host.output], 0.1f);
}

- (void)testVignetteDarkensTowardTheCorners
{
	FxGripOfxTestHost *host = hostOf(@"vignette_1");
	host.source = flat(simd_make_float4(0.8f, 0.4f, 0.2f, 1));
	[host set:@"Amount" to:@0];
	[self check:host frame:0 inset:0 accuracy:1e-4f equals:[](double, double) { return simd_float4{0.8f, 0.4f, 0.2f, 1}; }];
	[host set:@"Amount" to:@0.75];
	FxGripTilePixels *pixels = [self render:host frame:0];
	XCTAssertEqualWithAccuracy([pixels pixelAtX:16 y:10].x, 0.8f, 1e-3f);
	const simd_float4 corner = [pixels pixelAtX:0 y:0];
	XCTAssertLessThan(corner.x, 0.5f);
	XCTAssertEqualWithAccuracy(corner.x / corner.z, 4, 1e-3f);
	XCTAssertEqualWithAccuracy(corner.w, 1, 1e-6f);
	XCTAssertEqualWithAccuracy(corner.x, [pixels pixelAtX:31 y:19].x, 1e-4f);
}

- (void)testExposureDoublesTheColorForEachStop
{
	FxGripOfxTestHost *host = hostOf(@"exposure_1");
	[host set:@"Exposure" to:@2];
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0) * simd_make_float4(4, 4, 4, 1); }];
}

- (void)testWipeMovesItsEdgeAcross
{
	FxGripOfxTestHost *host = hostOf(@"wipe_1");
	const simd_float4 to = simd_make_float4(0, 0, 1, 1);
	host.wells[@([host idOf:@"SourceTo"])] = flat(to);
	const auto wipe = [&](double amount, double degrees) {
		return [&host, to, amount, degrees](double x, double y) {
			const double dx = std::cos(degrees * M_PI / 180);
			const double dy = std::sin(degrees * M_PI / 180);
			const double along = (x / 32 * dx + y / 20 * dy - std::min(dx, 0.0) - std::min(dy, 0.0)) / (std::fabs(dx) + std::fabs(dy));
			const float t = (float)std::clamp((amount * 1.1 - along) / 0.1, 0.0, 1.0);
			return host.source(x, y, 0) * (1 - t) + to * t;
		};
	};
	[self check:host frame:0 equals:wipe(0, 0)];
	[host set:@"Transition" to:@0.5];
	[self check:host frame:0 equals:wipe(0.5, 0)];
	[host set:@"Angle" to:@120];
	[self check:host frame:0 equals:wipe(0.5, 120)];
	host.tiles = 3;
	[self check:host frame:0 equals:wipe(0.5, 120)];
	[host set:@"Transition" to:@1];
	[self check:host frame:0 equals:[to](double, double) { return to; }];
}

#pragma mark - Resolve

- (void)testDissolveRunsAtItsSpeed
{
	FxGripOfxTestHost *host = hostOf(@"resolve_dissolvetransition_1");
	const simd_float4 to = simd_make_float4(1, 0, 0, 0.5f);
	host.wells[@([host idOf:@"SourceTo"])] = flat(to);
	const auto mix = [&](float t) { return [&host, to, t](double x, double y) { return host.source(x, y, 0) * (1 - t) + to * t; }; };
	[self check:host frame:0 equals:mix(0)];
	[host set:@"Transition" to:@0.25];
	[self check:host frame:0 equals:mix(0.25f)];
	[host set:@"Dissolve Speed" to:@3];
	[self check:host frame:0 equals:mix(0.75f)];
	[host set:@"Transition" to:@0.4];
	[self check:host frame:0 equals:mix(1)];
}

- (void)testBothFrameExamplesWeighThreeFrames
{
	for (NSString *name in @[ @"resolve_temporalblur_1", @"resolve_randomframeaccess_1" ]) {
		FxGripOfxTestHost *host = hostOf(name);
		host.source = squares();
		const auto weighed = [](double frame, double interval, double blend) {
			const double before = (frame - interval) * (frame - interval);
			const double after = (frame + interval) * (frame + interval);
			const double value = (before * (1 - blend) * blend + frame * frame * (1 - blend)) * blend + after * (1 - blend);
			const double alpha = ((1 - blend) * blend + 1 - blend) * blend + 1 - blend;
			return [=](double, double) { return simd_make_float4((float)value, (float)value, 0, (float)alpha); };
		};
		[self check:host frame:20 inset:0 accuracy:1e-3f equals:weighed(20, 2, 0.5)];
		[host set:@"Interval" to:@5];
		[host set:@"Blend" to:@0.25];
		[self check:host frame:30 inset:0 accuracy:1e-3f equals:weighed(30, 5, 0.25)];
		XCTAssertEqual(host.requests.count, 3u, @"%@", name);
	}
}

- (void)testGainScalesTheChannelsAndDisablesTheirSliders
{
	FxGripOfxTestHost *host = hostOf(@"resolve_gain_1");
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0); }];
	[host set:@"Scale" to:@2];
	[host set:@"Red" to:@0.5];
	[host set:@"Alpha" to:@0.25];
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0) * simd_make_float4(1, 2, 2, 0.25f); }];
	[host change:@"Scale Components" to:@NO];
	[host settle];
	for (NSString *channel in @[ @"Red", @"Green", @"Blue", @"Alpha" ]) {
		XCTAssertNotEqual([host parameterNamed:channel].flags & kFxParameterFlag_DISABLED, 0u, @"%@", channel);
	}
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0) * simd_make_float4(2, 2, 2, 1); }];
	[host change:@"Scale Components" to:@YES];
	[host settle];
	XCTAssertEqual([host parameterNamed:@"Red"].flags & kFxParameterFlag_DISABLED, 0u);
}

#pragma mark - Features

- (void)testTrailAveragesTheFramesOfTheShutter
{
	FxGripOfxTestHost *host = hostOf(@"trail_1");
	host.source = squares();
	// The shutter is open from 8 to 12. Its samples read the frames 9 to 12.
	const float red = (81 + 100 + 121 + 144) / 4.0f;
	[self check:host frame:10 inset:0 accuracy:1e-3f equals:[red](double, double) { return simd_float4{red, red, 0, 1}; }];
	[host set:@"Green" to:@NO];
	[self check:host frame:10 inset:0 accuracy:1e-3f equals:[red](double, double) { return simd_float4{red, 100, 0, 1}; }];
}

- (void)testProductScalesAndMarksWithoutALicense
{
	FxGripOfxTestHost *host = hostOf(@"product_2");
	const simd_float4 gray = simd_make_float4(0.25f, 0.25f, 0.25f, 1);
	host.size = CGSizeMake(64, 64);
	host.source = flat(gray);
	[host set:@"Gain" to:@6];
	[self check:host frame:0 equals:[](double, double) { return simd_float4{1.5f, 1.5f, 1.5f, 1}; }];
	[host set:@"Clip to White" to:@YES];
	[self check:host frame:0 equals:[](double, double) { return simd_float4{1, 1, 1, 1}; }];
	[host set:@"Gain" to:@1];
	[self pick:@"License: force Unlicensed" of:@"Debug" in:host];
	FxGripTilePixels *marked = [self render:host frame:0];
	float most = 0;
	for (NSInteger y = 0; y < 64; y++) {
		for (NSInteger x = 0; x < 64; x++) {
			most = std::max(most, simd_reduce_max(simd_abs([marked pixelAtX:x y:y] - gray)));
		}
	}
	XCTAssertGreaterThan(most, 0.05f);
	[self pick:@"License: force Licensed" of:@"Debug" in:host];
	[self check:host frame:0 equals:[gray](double, double) { return gray; }];
}

- (void)testProductShowsItsHiddenControl
{
	FxGripOfxTestHost *host = hostOf(@"product_2");
	XCTAssertNotEqual([host parameterNamed:@"Gain (Version 1)"].flags & kFxParameterFlag_HIDDEN, 0u);
	[self pick:@"Reveal" of:@"Debug" in:host];
	XCTAssertEqual([host parameterNamed:@"Gain (Version 1)"].flags & kFxParameterFlag_HIDDEN, 0u);
}

- (void)testBounceFallsAsItsStepsSay
{
	FxGripOfxTestHost *host = hostOf(@"bounce_1");
	host.size = CGSizeMake(200, 100);
	host.source = flat(simd_make_float4(0, 0, 0.5f, 1));
	const auto heightAt = [](int frame) {
		double height = 0.5;
		double speed = 0;
		for (int i = 0; i < frame; ++i) {
			speed -= 2.0 / 30;
			height += speed / 30;
			if (height - 0.1 < -0.4 && speed < 0) {
				height = -0.3;
				speed *= -0.8;
			}
		}
		return height;
	};
	// The camera is 25/12 away from the source and sees all of it. The square is 0.1 nearer.
	const double nearer = (25.0 / 12) / (25.0 / 12 - 0.1);
	for (const int frame : {40, 10, 25, 28}) {
		FxGripTilePixels *pixels = [self render:host frame:frame];
		double sum = 0;
		double at = 0;
		for (NSInteger y = 0; y < 100; y++) {
			const float red = [pixels pixelAtX:100 y:y].x;
			sum += red;
			at += red * (y + 0.5);
		}
		// Rows inside the frame only: the square is 20 pixels high and starts half outside.
		XCTAssertGreaterThan(sum, 10, @"frame %d", frame);
		XCTAssertEqualWithAccuracy(at / sum, 50 + heightAt(frame) * nearer * 100, 0.75, @"frame %d", frame);
		XCTAssertEqualWithAccuracy(sum, 20 * nearer, 1.0, @"frame %d", frame);
	}
}

- (void)testCutoutKeepsTheInsideOfThePath
{
	FxGripOfxTestHost *host = hostOf(@"cutout_1");
	host.size = CGSizeMake(64, 64);
	using namespace ofxgrip;
	const std::vector<Point2D> corners{{16, 8}, {48, 8}, {48, 40}, {16, 40}};
	[host set:@"Path" to:textOf(PathData::fromLocations(corners, true).toText())];
	const auto inside = [&](double x, double y) { return x > 16 && x < 48 && y > 8 && y < 40 ? host.source(x, y, 0) : simd_float4{0, 0, 0, 0}; };
	[self check:host frame:0 equals:inside];
	host.scaleX = host.scaleY = 0.5;
	[self check:host frame:0 equals:inside];
}

- (void)testFollowDarkensOutsideItsLight
{
	FxGripOfxTestHost *host = hostOf(@"follow_1");
	[host set:@"Region Lower Left" to:@[ @0.25, @0.2 ]];
	[host set:@"Region Upper Right" to:@[ @0.5, @0.6 ]];
	[host set:@"Light Center" to:@[ @0.5, @0.5 ]];
	[host set:@"Darkness" to:@0.75];
	[self check:host frame:0 equals:[&](double x, double y) {
		const float light = std::fabs(x - 16) < 4 && std::fabs(y - 10) < 4 ? 1 : 0.25f;
		return host.source(x, y, 0) * simd_make_float4(light, light, light, 1);
	}];
}

- (NSInteger)drawnPixels:(FxGripOfxTestHost *)host overlay:(FxGripOnScreenControl<FxOnScreenControl_v4> *)overlay
{
	FxGripTilePixels *pixels = [host draw:overlay];
	XCTAssertNotNil(pixels);
	NSInteger drawn = 0;
	for (NSInteger y = 0; y < (NSInteger)host.size.height * 2 + 20; y++) {
		for (NSInteger x = 0; x < (NSInteger)host.size.width * 2 + 20; x++) {
			drawn += [pixels pixelAtX:x y:y].w > 0 ? 1 : 0;
		}
	}
	return drawn;
}

/*! Clicks a button that opens the effect's window, and gives the view the effect draws in it. */
- (NSView *)open:(NSString *)button of:(FxGripOfxTestHost *)host
{
	[host click:button];
	for (int i = 0; i < 200 && host.window.contentView.subviews.count == 0; i++) {
		[NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
	}
	NSView *view = host.window.contentView.subviews.firstObject.subviews.firstObject;
	XCTAssertNotNil(view, @"%@", button);
	return view;
}

- (void)drag:(NSView *)view from:(NSPoint)from to:(NSPoint)to
{
	const auto event = [&](NSEventType type, NSPoint at) {
		return [NSEvent mouseEventWithType:type location:[view convertPoint:at toView:nil] modifierFlags:0 timestamp:0 windowNumber:view.window.windowNumber context:nil eventNumber:0 clickCount:1 pressure:1];
	};
	[view mouseDown:event(NSEventTypeLeftMouseDown, from)];
	[view mouseDragged:event(NSEventTypeLeftMouseDragged, to)];
	[view mouseUp:event(NSEventTypeLeftMouseUp, to)];
}

- (void)testGradesWindowEditsTheCurves
{
	using namespace ofxgrip;
	FxGripOfxTestHost *host = hostOf(@"grade_1");
	host.source = flat(simd_make_float4(0.5f, 0.5f, 0.5f, 1));
	FxGripTilePixels *before = [self render:host frame:0];
	NSView *view = [self open:@"Edit Curves" of:host];
	const NSInteger undos = host.undoGroups;
	// The first curve's middle lies 52 points below the top, and 64 points stand for the range of values.
	const NSPoint middle = NSMakePoint(view.bounds.size.width / 2, view.bounds.size.height - 52);
	[self drag:view from:middle to:NSMakePoint(middle.x, middle.y + 16)];
	[host settle];
	XCTAssertEqual(host.undoGroups, undos + 1);
	FxGripTilePixels *after = [self render:host frame:0];
	for (int channel = 0; channel < 3; channel++) {
		XCTAssertEqualWithAccuracy([before pixelAtX:3 y:3][channel], 0.5f, 1e-3f);
		XCTAssertEqualWithAccuracy([after pixelAtX:3 y:3][channel], 0.75f, 1e-2f);
	}
	XCTAssertEqual(host.refusedWrites, 0);
	XCTAssertNotNil([self open:@"Edit Levels" of:host]);
	XCTAssertEqual(host.windowsMade, 1);
	// The presets' browser opens from the menu, in the same window.
	NSView *levels = host.window.contentView.subviews.firstObject.subviews.firstObject;
	FxGripOfxTestParameter *menu = [host parameterNamed:@"Presets"];
	const NSUInteger browse = [menu.entries indexOfObject:@"Browse Presets..."];
	XCTAssertNotEqual(browse, NSNotFound);
	[host change:@"Presets" to:@(browse)];
	for (int i = 0; i < 100 && host.window.contentView.subviews.firstObject.subviews.firstObject == levels; i++) {
		[NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
	}
	XCTAssertNotEqual(host.window.contentView.subviews.firstObject.subviews.firstObject, levels);
	XCTAssertEqual(host.windowsMade, 1);
	// Tracker Options of Follow is a window too.
	XCTAssertNotNil([self open:@"Tracker Options" of:hostOf(@"follow_1")]);
}

- (void)testCutoutsOverlayEditsThePath
{
	using namespace ofxgrip;
	FxGripOfxTestHost *host = hostOf(@"cutout_1");
	host.size = CGSizeMake(64, 64);
	const std::vector<Point2D> corners{{16, 16}, {48, 16}, {48, 48}, {16, 48}};
	[host set:@"Path" to:textOf(PathData::fromLocations(corners, true).toText())];
	// The control leaves the instance state to the effect.
	id state = [host parameterNamed:@"State"].value;
	XCTAssertNotNil(state);
	FxGripOnScreenControl<FxOnScreenControl_v4> *overlay = [host overlay];
	const auto path = [&] {
		PathData data;
		XCTAssertTrue(PathData::fromText([[host parameterNamed:@"Path"].value UTF8String], data).ok());
		return data;
	};
	XCTAssertEqual(([host drag:overlay through:@[ @(NSMakePoint(16, 16)), @(NSMakePoint(2, 2)) ]]), 1);
	XCTAssertEqual(path().vertices().size(), 4u);
	XCTAssertEqualObjects([host parameterNamed:@"State"].value, state);
	XCTAssertEqualWithAccuracy(path().vertices()[0].location.x, 2, 1e-6);
	XCTAssertEqualWithAccuracy(path().vertices()[0].location.y, 2, 1e-6);
	// A press on the outline adds a corner.
	[host drag:overlay through:@[ @(NSMakePoint(48, 32)), @(NSMakePoint(60, 32)) ]];
	XCTAssertEqual(path().vertices().size(), 5u);
	XCTAssertEqualWithAccuracy(path().vertices()[2].location.x, 60, 1e-6);
	XCTAssertEqual(([host drag:overlay through:@[ @(NSMakePoint(5, 60)) ]]), 0);
	// The left edge of the outline runs from (2, 2) to (16, 48), and nothing lies left of it at the top.
	FxGripTilePixels *pixels = [host draw:overlay];
	NSInteger near = 0;
	NSInteger far = 0;
	for (NSInteger y = 0; y < 148; y++) {
		for (NSInteger x = 0; x < 148; x++) {
			const double u = (x + 0.5 - 10) / 2;
			const double v = 64 - (y + 0.5 - 10) / 2;
			const double distance = std::fabs((u - 2) * 46 - (v - 2) * 14) / std::hypot(46, 14);
			const bool drawn = [pixels pixelAtX:x y:y].w > 0;
			near += drawn && distance < 1 && v > 12 && v < 38 ? 1 : 0;
			far += drawn && v > 12 && v < 38 && u < 0 ? 1 : 0;
		}
	}
	XCTAssertGreaterThan(near, 30);
	XCTAssertEqual(far, 0);
	XCTAssertEqual(host.refusedWrites, 0);
}

- (void)testMovesOverlayTurnsAndMoves
{
	FxGripOfxTestHost *host = hostOf(@"move_1");
	host.size = CGSizeMake(320, 200);
	FxGripOnScreenControl<FxOnScreenControl_v4> *overlay = [host overlay];
	XCTAssertGreaterThan([self drawnPixels:host overlay:overlay], 50);
	// The dial's grip lies right of the center and turns about it. A quarter turn is 90 degrees.
	XCTAssertEqual(([host drag:overlay through:@[ @(NSMakePoint(180, 100)), @(NSMakePoint(174, 114)), @(NSMakePoint(160, 120)) ]]), 1);
	XCTAssertEqualWithAccuracy([[host parameterNamed:@"Rotate"].value doubleValue], M_PI_2, 1e-6);
	XCTAssertEqual(([host drag:overlay through:@[ @(NSMakePoint(160, 100)), @(NSMakePoint(120, 60)) ]]), 2);
	NSArray<NSNumber *> *center = [host parameterNamed:@"Center"].value;
	XCTAssertEqualWithAccuracy(center[0].doubleValue, 0.375, 1e-6);
	XCTAssertEqualWithAccuracy(center[1].doubleValue, 0.3, 1e-6);
	XCTAssertEqual([host parameterNamed:@"Center"].keys.count + [host parameterNamed:@"Rotate"].keys.count, 0u);
	// The parameter turns the render as well as the handle.
	XCTAssertNotNil([host renderFrame:0 error:NULL]);
	XCTAssertEqual(host.refusedWrites, 0);
}

- (void)testFollowsAndGainsOverlays
{
	FxGripOfxTestHost *gain = hostOf(@"resolve_gain_1");
	gain.size = CGSizeMake(320, 300);
	XCTAssertGreaterThan([self drawnPixels:gain overlay:[gain overlay]], 100);
	FxGripOfxTestHost *host = hostOf(@"follow_1");
	host.size = CGSizeMake(320, 200);
	[host set:@"Region Lower Left" to:@[ @0.25, @0.25 ]];
	[host set:@"Region Upper Right" to:@[ @0.5, @0.75 ]];
	FxGripOnScreenControl<FxOnScreenControl_v4> *overlay = [host overlay];
	XCTAssertGreaterThan([self drawnPixels:host overlay:overlay], 100);
	const NSInteger hit = [host drag:overlay through:@[ @(NSMakePoint(80, 50)), @(NSMakePoint(96, 60)) ]];
	XCTAssertNotEqual(hit, 0);
	XCTAssertEqualWithAccuracy([[host parameterNamed:@"Region Lower Left"].value[0] doubleValue], 0.3, 1e-6);
	XCTAssertEqualWithAccuracy([[host parameterNamed:@"Region Lower Left"].value[1] doubleValue], 0.3, 1e-6);
	XCTAssertEqualWithAccuracy([[host parameterNamed:@"Region Upper Right"].value[0] doubleValue], 0.5, 1e-6);
	XCTAssertEqual([host parameterNamed:@"Region Lower Left"].keys.count, 0u);
	XCTAssertEqual(host.refusedWrites, 0);
}

- (void)testFollowTracksItsRegion
{
	FxGripOfxTestHost *host = hostOf(@"follow_1");
	host.size = CGSizeMake(320, 200);
	host.frames = 12;
	// A patterned square of 48 units that moves 5 units right and 2 up in a frame, from (80, 60).
	host.source = ^simd_float4(double x, double y, double frame) {
		const double u = x - 80 - 5 * frame;
		const double v = y - 60 - 2 * frame;
		if (u < 0 || v < 0 || u >= 48 || v >= 48) {
			const float g = (float)(0.35 + 0.05 * std::sin(x * 0.21) * std::cos(y * 0.17));
			return simd_make_float4(g, g, g, 1);
		}
		const bool on = ((int)(u / 12) + (int)(v / 16)) % 2 == 0;
		return on ? simd_make_float4(1, 0.9f, 0.1f, 1) : simd_make_float4(0.1f, 0.05f, 0.4f, 1);
	};
	[host set:@"Region Lower Left" to:@[ @(80 / 320.0), @(60 / 200.0) ]];
	[host set:@"Region Upper Right" to:@[ @(128 / 320.0), @(108 / 200.0) ]];
	[host set:@"Darkness" to:@1];
	[self press:@"Track" of:host];
	XCTAssertEqual(host.analysisClip, 0);
	[host analyzeAtMost:100 between:nil];
	[host settle];
	NSDictionary<NSNumber *, NSArray<NSNumber *> *> *keys = [host parameterNamed:@"Light Center"].keys;
	XCTAssertEqual(keys.count, 12u);
	// The tracker alone, on the same pixels.
	using namespace ofxgrip;
	ObjectTracker tracker(TrackerLevel::Accurate);
	tracker.tracksRotation = false;
	std::vector<simd_float4> pixelsOfFrame(320 * 200);
	for (int frame = 0; frame < 12; frame++) {
		for (int y = 0; y < 200; y++) {
			for (int x = 0; x < 320; x++) {
				pixelsOfFrame[(size_t)(y * 320 + x)] = host.source(x + 0.5, y + 0.5, frame);
			}
		}
		ImageView view;
		view.desc.bounds = view.desc.regionOfDefinition = {0, 0, 320, 200};
		view.desc.depth = BitDepth::Float;
		view.desc.components = Components::RGBA;
		view.desc.premultiplication = Premultiplication::Premultiplied;
		view.data = reinterpret_cast<std::uint8_t*>(pixelsOfFrame.data());
		view.rowBytes = 320 * sizeof(simd_float4);
		RectD box{80 / 320.0, 60 / 200.0, 128 / 320.0, 108 / 200.0};
		if (frame == 0) {
			XCTAssertTrue(tracker.start(view, box));
		} else {
			const std::optional<TrackerSample> sample = tracker.track(view);
			XCTAssertTrue(sample.has_value());
			box = sample ? sample->box : RectD{};
		}
		XCTAssertEqualWithAccuracy(keys[@(frame)][0].doubleValue, (box.x1 + box.x2) / 2, 1e-9, @"frame %d", frame);
		XCTAssertEqualWithAccuracy(keys[@(frame)][1].doubleValue, (box.y1 + box.y2) / 2, 1e-9, @"frame %d", frame);
	}
	for (int frame = 2; frame < 12; frame++) {
		XCTAssertEqualWithAccuracy(keys[@(frame)][0].doubleValue * 320, 104 + 5 * frame, 4, @"frame %d", frame);
		XCTAssertEqualWithAccuracy(keys[@(frame)][1].doubleValue * 200, 84 + 2 * frame, 4, @"frame %d", frame);
	}
	FxGripTilePixels *pixels = [self render:host frame:10];
	XCTAssertEqual(simd_reduce_max(simd_abs([pixels pixelAtX:154 y:104] - host.source(154.5, 104.5, 10))), 0);
	XCTAssertEqual([pixels pixelAtX:90 y:70].x, 0);
}

- (void)testGradeAppliesPresetsAndLevels
{
	using namespace ofxgrip;
	FxGripOfxTestHost *host = hostOf(@"grade_1");
	host.source = flat(simd_make_float4(0.5f, 0.25f, 0.75f, 1));
	const auto check = [&](simd_float4 color) { [self check:host frame:0 inset:0 accuracy:2e-3f equals:[color](double, double) { return color; }]; };
	check(simd_make_float4(0.5f, 0.25f, 0.75f, 1));
	[self pick:@"Faded" of:@"Presets" in:host];
	check(simd_make_float4(0.5f, 0.35f, 0.65f, 1));
	[self pick:@"Warm" of:@"Presets" in:host];
	check(simd_make_float4(0.55f, 0.25f, 0.6f, 1));
	[host set:@"Curves" to:@""];
	HistogramLevels levels;
	levels.channel(HistogramChannel::Red).whiteIn = 0.5;
	levels.channel(HistogramChannel::Green).gamma = 2;
	levels.channel(HistogramChannel::Blue).blackIn = 0.5;
	[host set:@"Levels" to:textOf(levels.toText())];
	check(simd_make_float4(1, 0.5f, 0.5f, 1));
}

- (void)testRemoteTints
{
	FxGripOfxTestHost *host = hostOf(@"remote_1");
	[host set:@"Tint" to:@[ @0.5, @1, @0.25 ]];
	[self check:host frame:0 equals:[&](double x, double y) { return host.source(x, y, 0) * simd_make_float4(0.5f, 1, 0.25f, 1); }];
}

- (void)testTitleDrawsOnThePointAndFades
{
	FxGripOfxTestHost *host = hostOf(@"title_1");
	host.size = CGSizeMake(64, 64);
	host.frames = 21;
	host.source = flat(simd_make_float4(0.25f, 0.25f, 0.25f, 1));
	[host set:@"Text" to:@"H"];
	[host set:@"Size" to:@30];
	const auto brightest = [&](double frame, FxRect in) {
		FxGripTilePixels *pixels = [self render:host frame:frame];
		float most = 0;
		for (NSInteger y = in.bottom; y < in.top; y++) {
			for (NSInteger x = in.left; x < in.right; x++) {
				most = std::max(most, [pixels pixelAtX:x y:y].x);
			}
		}
		return most;
	};
	const FxRect whole = {.left = 0, .bottom = 0, .right = 64, .top = 64};
	XCTAssertGreaterThan(brightest(10, whole), 0.9f);
	[host set:@"Center" to:@[ @0.25, @0.25 ]];
	XCTAssertGreaterThan(brightest(10, (FxRect){.left = 0, .bottom = 0, .right = 32, .top = 32}), 0.9f);
	XCTAssertEqual(brightest(10, (FxRect){.left = 40, .bottom = 40, .right = 64, .top = 64}), 0.25f);
	[self press:@"Fade In and Out" of:host];
	NSDictionary<NSNumber *, id> *keys = [host parameterNamed:@"Opacity"].keys;
	NSLog(@"@@keys %@", keys);
	XCTAssertEqual(keys.count, 4u);
	XCTAssertEqual(brightest(0, whole), 0.25f);
	XCTAssertGreaterThan(brightest(10, whole), 0.9f);
	XCTAssertEqual(brightest(20, whole), 0.25f);
	[self press:@"Remove Fade" of:host];
	XCTAssertEqual([host parameterNamed:@"Opacity"].keys.count, 0u);
	XCTAssertGreaterThan(brightest(0, whole), 0.9f);
}

@end
