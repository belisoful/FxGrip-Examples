#import "OfxPortsHost.h"

@interface RampTests : XCTestCase
@end

@implementation RampTests

- (void)testRunsFromTheBottomToTheTop
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RampPort")];
	FxGripTilePixels *pixels = [host renderFrame:0];
	XCTAssertEqual(host.requests.count, 0);
	for (NSInteger y = 0; y < 48; y += 7) {
		const double t = (y + 0.5) / 48;
		OfxAssertPixel([pixels pixelAtX:9 y:y], t, t, t, 1, 1e-5);
	}
}

- (void)testTheColorsAreMultipliedByTheirAlpha
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RampPort")];
	[host setValue:@[ @1, @0.5, @0, @0.5 ] of:1];
	[host setValue:@[ @0, @0.5, @1, @1 ] of:2];
	const double t = 30.5 / 48, alpha = 0.5 + 0.5 * t;
	OfxAssertPixel([[host renderFrame:0] pixelAtX:3 y:30], (1 - t) * alpha, 0.5 * alpha, t * alpha, alpha, 1e-5);
}

- (void)testHalfSizeInATile
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RampPort")];
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 8, .bottom = 16, .right = 16, .top = 24}];
	const double t = 20.5 / 24;
	OfxAssertPixel([part pixelAtX:10 y:20], t, t, t, 1, 1e-5);
}

@end
