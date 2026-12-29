#import "OfxPortsHost.h"

@interface SpeedTests : XCTestCase
@end

@implementation SpeedTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"SpeedPort")];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return OfxFlat((float)round(CMTimeGetSeconds(request.requestTime) * 30), 0, 0, 1);
	};
	return host;
}

- (void)testBlendsTheFramesAroundTheTime
{
	OfxPortsHost *host = [self host];
	XCTAssertTrue(host.effect.mayRemapTime);
	OfxAssertPixel([[host renderFrame:5] pixelAtX:5 y:5], 5, 0, 0, 1, 1e-4);
	[host setValue:@0.5 of:1];
	OfxAssertPixel([[host renderFrame:5] pixelAtX:5 y:5], 2.5, 0, 0, 1, 1e-4);
	[host setValue:@20 of:2];
	OfxAssertPixel([[host renderFrame:5] pixelAtX:5 y:5], 12.5, 0, 0, 1, 1e-4);
	[host setValue:@3 of:1];
	OfxAssertPixel([[host renderFrame:22] pixelAtX:5 y:5], 26, 0, 0, 1, 1e-4);
	[host setValue:@-1 of:1];
	OfxAssertPixel([[host renderFrame:22] pixelAtX:5 y:5], 18, 0, 0, 1, 1e-4);
}

- (void)testTheEndsOfTheClip
{
	OfxPortsHost *host = [self host];
	host.duration = CMTimeMake(1, 1);
	[host setValue:@0.5 of:1];
	[host setValue:@59 of:2];
	// Frame 0 shows 29.5, and the clip's last frame is 29.
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 29, 0, 0, 1, 1e-4);
	OfxAssertPixel([[host renderFrame:5] pixelAtX:5 y:5], 0, 0, 0, 0, 1e-4);
}

- (void)testAFractionalFrameRateAtHalfSizeInATile
{
	OfxPortsHost *host = [self host];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return OfxFlat((float)round(CMTimeGetSeconds(request.requestTime) * 24000 / 1001), 0, 0, 1);
	};
	host.frameDuration = CMTimeMake(1001, 24000);
	host.scale = 0.5;
	[host setValue:@0.25 of:1];
	FxGripTilePixels *part = [host renderAtTime:CMTimeMake(1001 * 101, 24000) tile:(FxRect){.left = 8, .bottom = 4, .right = 16, .top = 12}];
	OfxAssertPixel([part pixelAtX:10 y:6], 25.25, 0, 0, 1, 1e-4);
}

@end
