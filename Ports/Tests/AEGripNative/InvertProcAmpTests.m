#import "NativeHost.h"

@interface InvertProcAmpTests : XCTestCase
@end

@implementation InvertProcAmpTests

static simd_double3 ProcAmp(simd_double3 straight, double brightness, double contrast, double degrees, double saturation)
{
	const simd_double3 rgb = 1 - simd_clamp(straight, 0.0, 1.0);
	double luma = 0.299 * rgb.x + 0.587 * rgb.y + 0.114 * rgb.z;
	const double u = (rgb.z - luma) / 1.772;
	const double v = (rgb.x - luma) / 1.402;
	luma = luma * contrast / 100 + brightness / 100;
	const double angle = degrees * M_PI / 180;
	const double u2 = (u * cos(angle) - v * sin(angle)) * saturation / 100;
	const double v2 = (v * cos(angle) + u * sin(angle)) * saturation / 100;
	return simd_make_double3(luma + 1.402 * v2, luma - 0.344136 * u2 - 0.714136 * v2, luma + 1.772 * u2);
}

- (void)testTheDefaultsInvert
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"InvertProcAmpPort")];
	XCTAssertEqualObjects([host nameOf:3], @"Hue");
	XCTAssertEqualObjects([host kindOf:3], @"angle");
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(0.1f, 0.2f, 0.4f, 0.5f);
	};
	// The straight color is (0.2, 0.4, 0.8).
	NativeAssertPixel([[host renderFrame:0] pixelAtX:9 y:7], simd_make_float4(0.4f, 0.3f, 0.1f, 0.5f), 1e-5, @"invert");
}

- (void)testAllFourControls
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"InvertProcAmpPort")];
	[host setValue:@12 of:1];
	[host setValue:@130 of:2];
	[host setValue:@(40 * M_PI / 180) of:3];
	[host setValue:@170 of:4];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		const float alpha = (x + 1) / 64.0f;
		// The last column is brighter than white, which the inversion takes as white.
		return simd_make_float4(simd_make_float3(x == 63 ? 1.5f : 0.8f, y / 48.0f, 0.3f) * alpha, alpha);
	};
	FxGripTilePixels *pixels = [host renderFrame:0];
	for (NSNumber *column in @[ @0, @20, @63 ]) {
		const int x = column.intValue;
		const float alpha = (x + 1) / 64.0f;
		const simd_double3 expected = ProcAmp(simd_make_double3(x == 63 ? 1.5 : 0.8, 31 / 48.0, 0.3), 12, 130, 40, 170) * alpha;
		NativeAssertPixel([pixels pixelAtX:x y:31], simd_make_float4(simd_float(expected), alpha), 1e-4, @"controls");
	}
}

- (void)testNoAlphaStaysClearAndATileMatches
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"InvertProcAmpPort")];
	host.scale = 0.5;
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return x < 32 ? simd_make_float4(0, 0, 0, 0) : simd_make_float4(x / 64.0f, y / 48.0f, 0, 1);
	};
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:NativeRect(12, 4, 20, 12)];
	NativeAssertPixel([part pixelAtX:13 y:5], simd_make_float4(0, 0, 0, 0), 0, @"clear");
	NativeAssertPixel([part pixelAtX:18 y:9], simd_make_float4(1 - 36 / 64.0f, 1 - 18 / 48.0f, 1, 1), 1e-5, @"tile");
}

@end
