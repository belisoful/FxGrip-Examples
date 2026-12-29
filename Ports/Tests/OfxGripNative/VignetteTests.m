#import "OfxPortsHost.h"

@interface VignetteTests : XCTestCase
@end

@implementation VignetteTests

// What the effect multiplies the color by, at a pixel of a picture of that size.
static double Factor(double x, double y, double width, double height, double amount, double radius, double softness)
{
	const double u = (x + 0.5) / width * 2 - 1, v = (y + 0.5) / height * 2 - 1;
	const double t = MIN(MAX((hypot(u, v) / M_SQRT2 - radius) / MAX(softness, 0.0001), 0), 1);
	return 1 - amount * t * t * (3 - 2 * t);
}

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"VignettePort")];
	host.source = OfxFlat(0.8f, 0.4f, 0.2f, 0.9f);
	return host;
}

- (void)testTheCornersDarkenAndTheCenterStays
{
	OfxPortsHost *host = [self host];
	[host setValue:@0.75 of:1];
	[host setValue:@0.25 of:3];
	FxGripTilePixels *pixels = [host renderFrame:0];
	const int places[][2] = {{0, 0}, {63, 47}, {32, 24}, {50, 5}, {3, 24}};
	for (int i = 0; i < 5; i++) {
		const int x = places[i][0], y = places[i][1];
		const double factor = Factor(x, y, 64, 48, 0.75, 0.25, 0.5);
		OfxAssertPixel([pixels pixelAtX:x y:y], 0.8 * factor, 0.4 * factor, 0.2 * factor, 0.9, 1e-4);
	}
	XCTAssertLessThan([pixels pixelAtX:0 y:0].x, 0.25);
}

- (void)testHalfSizeInATile
{
	OfxPortsHost *host = [self host];
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 24, .bottom = 0, .right = 32, .top = 8}];
	const double factor = Factor(30, 1, 32, 24, 0.5, 0.5, 0.5);
	OfxAssertPixel([part pixelAtX:30 y:1], 0.8 * factor, 0.4 * factor, 0.2 * factor, 0.9, 1e-4);
	XCTAssertLessThan(factor, 0.75);
}

- (void)testTheMaskAndTheMix
{
	OfxPortsHost *host = [self host];
	[host setValue:@1 of:1];
	[host setValue:@0.5 of:7];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return request.parameterID != 5 ? nil : ^simd_float4(NSInteger x, NSInteger y) {
			return simd_make_float4(0, 0, 0, y < 24 ? 1.0f : 0.0f);
		};
	};
	FxGripTilePixels *pixels = [host renderFrame:0];
	const double factor = Factor(1, 1, 64, 48, 0.5, 0.5, 0.5);
	OfxAssertPixel([pixels pixelAtX:1 y:1], 0.8 * factor, 0.4 * factor, 0.2 * factor, 0.9, 1e-4);
	OfxAssertPixel([pixels pixelAtX:1 y:46], 0.8, 0.4, 0.2, 0.9, 1e-4);
	[host setValue:@YES of:6];
	pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:1 y:1], 0.8, 0.4, 0.2, 0.9, 1e-4);
	OfxAssertPixel([pixels pixelAtX:1 y:46], 0.8 * factor, 0.4 * factor, 0.2 * factor, 0.9, 1e-4);
}

@end
