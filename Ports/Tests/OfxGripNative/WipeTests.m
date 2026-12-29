#import "OfxPortsHost.h"

@interface WipeTests : XCTestCase
@end

@implementation WipeTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"WipePort")];
	host.source = OfxFlat(1, 0, 0, 1);
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return request.parameterID == 1 ? OfxFlat(0, 0, 1, 1) : nil;
	};
	return host;
}

- (void)testTheEdgeCrossesTheFrameAlongTheAngle
{
	OfxPortsHost *host = [self host];
	FxGripTilePixels *pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:2 y:5], 0, 0, 1, 1, 1e-5);
	OfxAssertPixel([pixels pixelAtX:61 y:5], 1, 0, 0, 1, 1e-5);
	[host setValue:@(M_PI) of:3];
	pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:2 y:5], 1, 0, 0, 1, 1e-5);
	OfxAssertPixel([pixels pixelAtX:61 y:5], 0, 0, 1, 1, 1e-5);
	[host setValue:@(M_PI_2) of:3];
	pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:5 y:1], 0, 0, 1, 1, 1e-5);
	OfxAssertPixel([pixels pixelAtX:5 y:46], 1, 0, 0, 1, 1e-5);
}

- (void)testProgressCoversTheWholeWay
{
	OfxPortsHost *host = [self host];
	[host animate:2 with:^id(CMTime time) {
		return @(CMTimeGetSeconds(time) * 3);
	}];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:0 y:5], 1, 0, 0, 1, 1e-5);
	OfxAssertPixel([[host renderFrame:10] pixelAtX:63 y:5], 0, 0, 1, 1, 1e-5);
}

- (void)testTheSoftEdgeAtHalfSizeInATile
{
	OfxPortsHost *host = [self host];
	host.scale = 0.5;
	[host setValue:@0.6 of:4];
	[host setValue:@(M_PI / 6) of:3];
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 12, .bottom = 8, .right = 20, .top = 16}];
	const double dx = cos(M_PI / 6), dy = sin(M_PI / 6);
	const double along = ((15 + 0.5) / 32 * dx + (10 + 0.5) / 24 * dy) / (dx + dy);
	const double shown = (0.5 * 1.6 - along) / 0.6;
	XCTAssertGreaterThan(shown, 0.3);
	XCTAssertLessThan(shown, 0.9);
	OfxAssertPixel([part pixelAtX:15 y:10], 1 - shown, 0, shown, 1, 1e-4);
}

@end
