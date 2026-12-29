#import "NativeHost.h"

@interface GammaTableTests : XCTestCase
@end

@implementation GammaTableTests

- (void)testOneChangesNothing
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"GammaTablePort")];
	NativeAssertPixel([[host renderFrame:0] pixelAtX:30 y:20], simd_make_float4(30 / 64.0f, 20 / 48.0f, 0.25f, 1), 0, @"gamma 1");
}

- (void)testTheStraightColorIsRaised
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"GammaTablePort")];
	[host setValue:@1.8 of:1];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return x == 0 ? simd_make_float4(0, 0, 0, 0) : simd_make_float4(0.1f, 0.2f, 0.6f, 0.5f);
	};
	FxGripTilePixels *pixels = [host renderFrame:0];
	// The blue is brighter than white and stays so.
	const simd_float4 expected = simd_make_float4(pow(0.2, 1 / 1.8) / 2, pow(0.4, 1 / 1.8) / 2, pow(1.2, 1 / 1.8) / 2, 0.5);
	NativeAssertPixel([pixels pixelAtX:5 y:5], expected, 1e-5, @"gamma 1.8");
	NativeAssertPixel([pixels pixelAtX:0 y:5], simd_make_float4(0, 0, 0, 0), 0, @"clear");
}

- (void)testAGammaOfZeroLeavesOnlyWhite
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"GammaTablePort")];
	[host setValue:@0 of:1];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(1, 0.9f, 0, 1);
	};
	NativeAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], simd_make_float4(1, 0, 0, 1), 1e-6, @"gamma 0");
}

@end
