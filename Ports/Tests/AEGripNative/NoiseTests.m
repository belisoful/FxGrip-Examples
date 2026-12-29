#import "NativeHost.h"

@interface NoiseTests : XCTestCase
@end

@implementation NoiseTests

// The numbers of the original.
static float NoiseLight(uint32_t x, uint32_t y, uint32_t seed)
{
	uint32_t h = x * 0x9E3779B1u ^ y * 0x85EBCA77u ^ seed * 0xC2B2AE3Du;
	h = (h ^ (h >> 15)) * 0x2C1B3C6Du;
	h = (h ^ (h >> 12)) * 0x297A2D39u;
	return (float)(h ^ (h >> 15)) / 4294967296.0f;
}

- (void)testEachFrameHasItsOwnNoise
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"NoisePort")];
	XCTAssertTrue(host.effect.variesWhenParamsAreStatic);
	[host setValue:@0.6 of:1];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(0.1f, 0.2f, 0.4f, 0.5f);
	};
	for (NSNumber *frame in @[ @0, @7, @299 ]) {
		FxGripTilePixels *pixels = [host renderFrame:frame.integerValue];
		// Row 10 from below is row 37 from the top.
		const float light = NoiseLight(23, 37, frame.unsignedIntValue) * 0.6f * 0.5f;
		NativeAssertPixel([pixels pixelAtX:23 y:10], simd_make_float4(0.1f + light, 0.2f + light, 0.4f + light, 0.5f), 1e-5, @"noise");
	}
}

- (void)testATileAndHalfSizeCountPixelsFromTheUpperLeft
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"NoisePort")];
	host.scale = 0.5;
	[host setValue:@1 of:1];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(0, 0, 0, 1);
	};
	const float light = NoiseLight(13, 23 - 6, 2);
	FxGripTilePixels *part = [host renderAtTime:CMTimeMake(2, 30) tile:NativeRect(8, 4, 16, 12)];
	NativeAssertPixel([part pixelAtX:13 y:6], simd_make_float4(light, light, light, 1), 1e-5, @"tile");
}

@end
