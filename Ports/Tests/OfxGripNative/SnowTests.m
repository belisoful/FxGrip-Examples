#import "OfxPortsHost.h"

@interface SnowTests : XCTestCase
@end

@implementation SnowTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"SnowPort")];
	host.hasSpace = YES;
	host.source = OfxFlat(0, 0, 0.25f, 1);
	return host;
}

// Counts the pixels brighter than `level`. Flakes are white, and the source has no red.
static NSUInteger Lit(FxGripTilePixels *pixels, float level)
{
	NSUInteger count = 0;
	for (NSUInteger i = 0; i < pixels.width * pixels.height; i++) {
		count += pixels.pixels[i].x > level;
	}
	return count;
}

static double Difference(FxGripTilePixels *a, FxGripTilePixels *b)
{
	double sum = 0;
	for (NSUInteger i = 0; i < a.width * a.height; i++) {
		sum += simd_reduce_add(simd_abs(a.pixels[i] - b.pixels[i]));
	}
	return sum;
}

- (void)testNoFlakesLeaveTheSource
{
	OfxPortsHost *host = [self host];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(x / 64.0f, y / 48.0f, 0.25f, 1);
	};
	[host setValue:@0 of:1];
	FxGripTilePixels *pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:16 y:12], 0.25, 0.25, 0.25, 1, 0.01);
	OfxAssertPixel([pixels pixelAtX:48 y:36], 0.75, 0.75, 0.25, 1, 0.01);
}

- (void)testSnowFallsInFrontOfTheSource
{
	OfxPortsHost *host = [self host];
	[host setValue:@200 of:1];
	[host setValue:@0.08 of:2];
	FxGripTilePixels *pixels = [host renderFrame:0];
	XCTAssertGreaterThan(Lit(pixels, 0.2f), 50);
	XCTAssertLessThan(Lit(pixels, 0.2f), pixels.width * pixels.height);
	XCTAssertTrue([host.effect variesWhenParamsAreStatic]);
}

- (void)testAFrameRepeatsAndTheNextOneDoesNot
{
	OfxPortsHost *host = [self host];
	[host setValue:@200 of:1];
	[host setValue:@0.08 of:2];
	FxGripTilePixels *first = [host renderFrame:0];
	FxGripTilePixels *later = [host renderFrame:10];
	XCTAssertGreaterThan(Difference(first, later), 10);
	XCTAssertLessThan(Difference(first, [host renderFrame:0]), 0.01);
	OfxPortsHost *other = [self host];
	[other setValue:@200 of:1];
	[other setValue:@0.08 of:2];
	XCTAssertLessThan(Difference(later, [other renderFrame:10]), 0.01);
	[host setValue:@5 of:4];
	XCTAssertGreaterThan(Difference(first, [host renderFrame:0]), 10);
}

// The flakes start above the camera's view, so without speed none comes into it.
- (void)testSnowWithoutSpeedStaysOutOfView
{
	OfxPortsHost *host = [self host];
	[host setValue:@200 of:1];
	[host setValue:@0 of:3];
	XCTAssertEqual(Lit([host renderFrame:0], 0.01f), 0);
}

- (void)testATileIsAPartOfTheFrame
{
	OfxPortsHost *host = [self host];
	[host setValue:@200 of:1];
	[host setValue:@0.08 of:2];
	FxGripTilePixels *whole = [host renderFrame:4];
	FxGripTilePixels *part = [host renderAtTime:CMTimeMultiply(host.frameDuration, 4) tile:(FxRect){.left = 24, .bottom = 8, .right = 56, .top = 40}];
	for (NSInteger y = 8; y < 40; y++) {
		for (NSInteger x = 24; x < 56; x++) {
			const simd_float4 expected = [whole pixelAtX:x y:y];
			OfxAssertPixel([part pixelAtX:x y:y], expected.x, expected.y, expected.z, expected.w, 1e-3);
		}
	}
}

- (void)testAHalfSizeRenderShowsTheSameSnow
{
	OfxPortsHost *host = [self host];
	[host setValue:@200 of:1];
	[host setValue:@0.2 of:2];
	FxGripTilePixels *whole = [host renderFrame:4];
	host.scale = 0.5;
	FxGripTilePixels *half = [host renderFrame:4];
	XCTAssertEqual(half.width, whole.width / 2);
	double sum = 0, light = 0;
	for (NSInteger y = 0; y < 24; y++) {
		for (NSInteger x = 0; x < 32; x++) {
			const simd_float4 mean = ([whole pixelAtX:2 * x y:2 * y] + [whole pixelAtX:2 * x + 1 y:2 * y] + [whole pixelAtX:2 * x y:2 * y + 1] + [whole pixelAtX:2 * x + 1 y:2 * y + 1]) / 4;
			sum += fabsf(mean.x - [half pixelAtX:x y:y].x);
			light += mean.x;
		}
	}
	// A half-size picture that is one pixel off differs by more than a tenth of its light.
	XCTAssertLessThan(sum, 0.05 * light);
}

@end
