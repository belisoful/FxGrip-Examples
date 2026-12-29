#import "OfxPortsHost.h"

@interface RandomFrameAccessTests : XCTestCase
@end

@implementation RandomFrameAccessTests

// Each frame shows its number.
static PortsPixels Numbered(FxImageTileRequest *request)
{
	return OfxFlat((float)round(CMTimeGetSeconds(request.requestTime) * 30), 0.5f, 0, 1);
}

static double Blended(double blend, double before, double now, double after)
{
	return ((before * (1 - blend) * blend) + now * (1 - blend)) * blend + after * (1 - blend);
}

- (void)testBlendsThreeFrames
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RandomFrameAccessPort")];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return Numbered(request);
	};
	const int intervals[] = {0, 2, 5};
	const double blends[] = {0, 0.5, 0.9};
	for (int i = 0; i < 3; i++) {
		for (int b = 0; b < 3; b++) {
			const int interval = intervals[i];
			const double blend = blends[b];
			[host setValue:@(blend) of:1];
			[host setValue:@(interval) of:2];
			OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], Blended(blend, 10 - interval, 10, 10 + interval), Blended(blend, 0.5, 0.5, 0.5), 0, Blended(blend, 1, 1, 1), 1e-4);
		}
	}
}

- (void)testAFrameOutsideTheClipIsEmpty
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RandomFrameAccessPort")];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return Numbered(request);
	};
	OfxAssertPixel([[host renderFrame:1] pixelAtX:5 y:5], Blended(0.5, 0, 1, 3), Blended(0.5, 0, 0.5, 0.5), 0, Blended(0.5, 0, 1, 1), 1e-4);
}

- (void)testHalfSizeInATile
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RandomFrameAccessPort")];
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:CMTimeMake(1, 3) tile:(FxRect){.left = 8, .bottom = 4, .right = 16, .top = 12}];
	const double part32 = Blended(0.5, 20 / 64.0, 20 / 64.0, 20 / 64.0), part24 = Blended(0.5, 12 / 48.0, 12 / 48.0, 12 / 48.0);
	OfxAssertPixel([part pixelAtX:10 y:6], part32, part24, Blended(0.5, 0.25, 0.25, 0.25), Blended(0.5, 1, 1, 1), 1e-5);
}

@end
