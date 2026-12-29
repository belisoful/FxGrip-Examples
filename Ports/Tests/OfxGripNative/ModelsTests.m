#import "OfxPortsHost.h"

@interface ModelsTests : XCTestCase
@end

@implementation ModelsTests

#pragma mark - Soft Focus

- (OfxPortsHost *)softFocus
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"SoftFocusPort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return x < 32 ? simd_make_float4(0, 0, 0, 1) : simd_make_float4(1, 1, 1, 1);
	};
	[host setValue:@2 of:1];
	return host;
}

- (void)testSoftFocusAveragesTheNeighbors
{
	OfxPortsHost *host = [self softFocus];
	FxGripTilePixels *pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:20 y:10], 0, 0, 0, 1, 1e-4);
	OfxAssertPixel([pixels pixelAtX:31 y:10], 0.4, 0.4, 0.4, 1, 1e-4);
	OfxAssertPixel([pixels pixelAtX:33 y:10], 0.8, 0.8, 0.8, 1, 1e-4);
	OfxAssertPixel([pixels pixelAtX:63 y:47], 1, 1, 1, 1, 1e-4);
}

- (void)testSoftFocusReadsBeyondItsTileAndScalesItsRadius
{
	OfxPortsHost *host = [self softFocus];
	host.scale = 0.5;
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(x < 32 ? 0 : 1, y < 24 ? 0 : 1, 0, 1);
	};
	[host setValue:@6 of:1];
	// The radius is 3 here, and the edges are at x 16 and y 12.
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 16, .bottom = 4, .right = 24, .top = 12}];
	XCTAssertEqual(host.sourceTile.left, 13);
	XCTAssertEqual(host.sourceTile.top, 15);
	OfxAssertPixel([part pixelAtX:16 y:11], 4 / 7.0, 3 / 7.0, 0, 1, 1e-4);
	OfxAssertPixel([part pixelAtX:18 y:9], 6 / 7.0, 1 / 7.0, 0, 1, 1e-4);
	OfxAssertPixel([part pixelAtX:19 y:4], 1, 0, 0, 1, 1e-4);
}

- (void)testSoftFocusFollowsAChangeAtTheSameFrame
{
	OfxPortsHost *host = [self softFocus];
	OfxAssertPixel([[host renderFrame:3] pixelAtX:31 y:10], 0.4, 0.4, 0.4, 1, 1e-4);
	OfxAssertPixel([[host renderFrame:3] pixelAtX:31 y:10], 0.4, 0.4, 0.4, 1, 1e-4);
	[host setValue:@1 of:1];
	OfxAssertPixel([[host renderFrame:3] pixelAtX:31 y:10], 1 / 3.0, 1 / 3.0, 1 / 3.0, 1, 1e-4);
	host.source = OfxFlat(0.5f, 0.25f, 0, 1);
	OfxAssertPixel([[host renderFrame:3] pixelAtX:31 y:10], 0.5, 0.25, 0, 1, 1e-4);
}

#pragma mark - Clouds

// The model again, from its definition.
static double Lattice(int64_t x, int64_t y, uint32_t seed)
{
	uint32_t h = seed * 374761393u + (uint32_t)x * 668265263u + (uint32_t)y * 2246822519u;
	h = (h ^ (h >> 13)) * 1274126177u;
	return (h ^ (h >> 16)) / 4294967295.0;
}

static double CloudAt(int x, int y, uint32_t seed, double detail)
{
	double sum = 0;
	for (int octave = 0; octave < 4; octave++) {
		const double u = x * detail / 144 * (1 << octave), v = y * detail / 144 * (1 << octave);
		const double fx = u - floor(u), fy = v - floor(v);
		const double ex = fx * fx * (3 - 2 * fx), ey = fy * fy * (3 - 2 * fy);
		const int64_t i = (int64_t)floor(u), j = (int64_t)floor(v);
		const uint32_t s = seed + (uint32_t)octave;
		sum += ((Lattice(i, j, s) * (1 - ex) + Lattice(i + 1, j, s) * ex) * (1 - ey) + (Lattice(i, j + 1, s) * (1 - ex) + Lattice(i + 1, j + 1, s) * ex) * ey) / (2 << octave);
	}
	return sum;
}

- (void)testCloudsFillTheFrameAndFollowTheSeed
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"CloudsPort")];
	// At the model's own size, each pixel is one of its pixels.
	host.frame = (FxRect){.right = 256, .top = 144};
	for (NSNumber *seed in @[ @0, @5 ]) {
		[host setValue:seed of:1];
		FxGripTilePixels *pixels = [host renderFrame:0];
		XCTAssertEqual(host.requests.count, 0);
		for (int x = 0; x < 256; x += 51) {
			const double gray = CloudAt(x, x / 2, seed.unsignedIntValue, 6);
			OfxAssertPixel([pixels pixelAtX:x y:x / 2], gray, gray, gray, 1, 1e-4);
		}
	}
}

- (void)testCloudsAtHalfSizeInATileAndAtAnotherTime
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"CloudsPort")];
	host.frame = (FxRect){.right = 256, .top = 144};
	host.scale = 0.5;
	[host setValue:@12 of:2];
	FxGripTilePixels *part = [host renderAtTime:CMTimeMake(1, 1) tile:(FxRect){.left = 32, .bottom = 16, .right = 48, .top = 32}];
	// A pixel of a half-size frame lies between four of the model's pixels.
	const double gray = (CloudAt(80, 40, 0, 12) + CloudAt(81, 40, 0, 12) + CloudAt(80, 41, 0, 12) + CloudAt(81, 41, 0, 12)) / 4;
	OfxAssertPixel([part pixelAtX:40 y:20], gray, gray, gray, 1, 1e-4);
}

#pragma mark - Light Leak

static double Glow(double place, int frame)
{
	const double d = place - frame / 47.0;
	return exp(-d * d * 24);
}

- (void)testLightLeakShowsItsClipOnceItIsMade
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"LightLeakPort")];
	host.frame = (FxRect){.right = 128, .top = 72};
	host.source = OfxFlat(0.1f, 0.1f, 0.1f, 0.5f);
	OfxAssertPixel([[host renderFrame:0] pixelAtX:1 y:10], 0.1, 0.1, 0.1, 0.5, 1e-5);
	[host.effect parameterClicked:1];
	FxGripMLVideoEffect *effect = (FxGripMLVideoEffect *)host.effect;
	for (int i = 0; i < 1000 && effect.generationState == FxGripMLVideoStateGenerating; i++) {
		[NSThread sleepForTimeInterval:0.005];
	}
	XCTAssertEqual(effect.generationState, FxGripMLVideoStateReady, @"%@", effect.generationError);
	double glow = Glow(1.5 / 64, 10) * 0.5;
	OfxAssertPixel([[host renderFrame:10] pixelAtX:2 y:10], 0.1 + glow, 0.1 + glow * 0.45, 0.1 + glow * 0.1, 0.5, 1e-5);
	// The clip repeats after 48 frames.
	glow = Glow(60.5 / 64, 47) * 0.5;
	OfxAssertPixel([[host renderFrame:95] pixelAtX:121 y:10], 0.1 + glow, 0.1 + glow * 0.45, 0.1 + glow * 0.1, 0.5, 1e-5);
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:CMTimeMake(47, 30) tile:(FxRect){.left = 40, .bottom = 8, .right = 64, .top = 24}];
	OfxAssertPixel([part pixelAtX:60 y:10], 0.1 + glow, 0.1 + glow * 0.45, 0.1 + glow * 0.1, 0.5, 1e-5);
}

@end
