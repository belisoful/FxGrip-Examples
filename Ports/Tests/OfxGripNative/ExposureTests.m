#import "OfxPortsHost.h"

@interface ExposureTests : XCTestCase
@end

@implementation ExposureTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"ExposurePort")];
	host.source = OfxFlat(0.1f, 0.2f, 0.3f, 0.5f);
	return host;
}

- (void)testAStopDoublesTheLightAndKeepsTheAlpha
{
	OfxPortsHost *host = [self host];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:7], 0.1, 0.2, 0.3, 0.5, 1e-5);
	[host setValue:@1 of:1];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:7], 0.2, 0.4, 0.6, 0.5, 1e-5);
	[host setValue:@-2 of:1];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:7], 0.025, 0.05, 0.075, 0.5, 1e-5);
}

- (void)testMixBlendsWithTheSource
{
	OfxPortsHost *host = [self host];
	[host setValue:@1 of:1];
	[host setValue:@0.5 of:4];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:7], 0.15, 0.3, 0.45, 0.5, 1e-5);
}

- (void)testTheMaskLimitsTheEffectAndAnEmptyWellDoesNot
{
	OfxPortsHost *host = [self host];
	[host setValue:@1 of:1];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		if (request.parameterID != 2) {
			return nil;
		}
		return ^simd_float4(NSInteger x, NSInteger y) {
			return simd_make_float4(0, 0, 0, x < 32 ? (y < 24 ? 1.0f : 0.5f) : 0.0f);
		};
	};
	FxGripTilePixels *pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:10 y:10], 0.2, 0.4, 0.6, 0.5, 1e-5);
	OfxAssertPixel([pixels pixelAtX:10 y:40], 0.15, 0.3, 0.45, 0.5, 1e-5);
	OfxAssertPixel([pixels pixelAtX:50 y:10], 0.1, 0.2, 0.3, 0.5, 1e-5);
	[host setValue:@YES of:3];
	pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:10 y:10], 0.1, 0.2, 0.3, 0.5, 1e-5);
	OfxAssertPixel([pixels pixelAtX:50 y:10], 0.2, 0.4, 0.6, 0.5, 1e-5);
	// Without an image, Invert Mask has nothing to invert.
	host.sourceForRequest = nil;
	OfxAssertPixel([[host renderFrame:0] pixelAtX:50 y:10], 0.2, 0.4, 0.6, 0.5, 1e-5);
}

- (void)testHalfSizeInATileUsesTheSamePlaceOfTheMask
{
	OfxPortsHost *host = [self host];
	host.scale = 0.5;
	[host setValue:@1 of:1];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return request.parameterID != 2 ? nil : ^simd_float4(NSInteger x, NSInteger y) {
			return simd_make_float4(0, 0, 0, x >= 32 && y >= 24 ? 1.0f : 0.0f);
		};
	};
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 12, .bottom = 8, .right = 20, .top = 16}];
	XCTAssertEqual(part.width, 8);
	OfxAssertPixel([part pixelAtX:17 y:13], 0.2, 0.4, 0.6, 0.5, 1e-5);
	OfxAssertPixel([part pixelAtX:14 y:13], 0.1, 0.2, 0.3, 0.5, 1e-5);
	OfxAssertPixel([part pixelAtX:17 y:10], 0.1, 0.2, 0.3, 0.5, 1e-5);
}

@end
