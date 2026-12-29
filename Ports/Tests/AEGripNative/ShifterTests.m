#import "NativeHost.h"

@interface ShifterTests : XCTestCase
@end

@implementation ShifterTests

static simd_float4 ShifterPicture(NSInteger x, NSInteger y)
{
	const float alpha = 0.25f + 0.75f * ((x * 7 + y * 3) % 11) / 10.0f;
	return simd_make_float4(simd_make_float3(x / 64.0f, y / 48.0f, (x + y) % 5 / 4.0f) * alpha, alpha);
}

static simd_float4 Read(NSInteger x, NSInteger y)
{
	return x < 0 || y < 0 || x >= 64 || y >= 48 ? simd_make_float4(0, 0, 0, 0) : ShifterPicture(x, y);
}

// Reads between the pixels around a position, whose centers are at a half.
static simd_float4 Between(double x, double y)
{
	const double left = floor(x - 0.5);
	const double bottom = floor(y - 0.5);
	const float fx = x - 0.5 - left;
	const float fy = y - 0.5 - bottom;
	const simd_float4 below = Read(left, bottom) * (1 - fx) + Read(left + 1, bottom) * fx;
	const simd_float4 above = Read(left, bottom + 1) * (1 - fx) + Read(left + 1, bottom + 1) * fx;
	return below * (1 - fy) + above * fy;
}

- (NativeHost *)host
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"ShifterPort")];
	host.source = ^(NSInteger x, NSInteger y) { return ShifterPicture(x, y); };
	return host;
}

- (void)testTheDefaultPutsTheMiddleAtTheUpperLeft
{
	NativeHost *host = [self host];
	XCTAssertEqualObjects([host valueOf:1], (@[ @0.1, @0.9 ]));
	FxGripTilePixels *pixels = [host renderFrame:0];
	const double dx = 0.1 * 64 - 32;
	const double dy = 0.9 * 48 - 24;
	for (NSValue *place in @[ @(NSMakePoint(2, 40)), @(NSMakePoint(30, 21)), @(NSMakePoint(50, 5)) ]) {
		const int x = place.pointValue.x;
		const int y = place.pointValue.y;
		const simd_float4 expected = (ShifterPicture(x, y) + Between(x + 0.5 - dx, y + 0.5 - dy)) / 2;
		// A GPU reads between pixels with weights of 8 bits.
		NativeAssertPixel([pixels pixelAtX:x y:y], expected, 6e-3, NSStringFromPoint(place.pointValue));
	}
}

- (void)testAWholeStepIsExactAndATileMatches
{
	NativeHost *host = [self host];
	[host setValue:@[ @(40 / 64.0), @(18 / 48.0) ] of:1];    // 8 to the right and 6 down
	[host setValue:@0.3 of:2];
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:NativeRect(4, 10, 20, 26)];
	for (int x = 4; x < 20; x++) {
		const simd_float4 expected = ShifterPicture(x, 17) * 0.7f + Read(x - 8, 23) * 0.3f;
		NativeAssertPixel([part pixelAtX:x y:17], expected, 1e-5, @"whole step");
	}
	XCTAssertTrue(FxGripRectContainsRect(host.sourceTile, NativeRect(0, 10, 20, 32)));
	XCTAssertTrue(host.sourceTile.right <= 22 && host.sourceTile.top <= 34);
}

- (void)testHalfSizeMovesHalfAsFar
{
	NativeHost *host = [self host];
	host.scale = 0.5;
	[host setValue:@[ @(40 / 64.0), @0.5 ] of:1];
	[host setValue:@1 of:2];
	NativeAssertPixel([[host renderFrame:0] pixelAtX:14 y:9], ShifterPicture(20, 18), 1e-5, @"half size");
}

@end
