#import "OfxPortsHost.h"

@interface VectorScaleTests : XCTestCase
@end

@implementation VectorScaleTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"VectorScalePort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(x - 32, y, 7, 1);
	};
	[host setValue:@2 of:1];
	[host setValue:@-0.5 of:2];
	return host;
}

- (void)testScalesTheVectors
{
	OfxPortsHost *host = [self host];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:10 y:20], -44, -10, 7, 1, 1e-4);
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 4, .bottom = 4, .right = 12, .top = 12}];
	OfxAssertPixel([part pixelAtX:5 y:10], -44, -10, 7, 1, 1e-4);
}

- (void)testShowsTheLengthOfTheMotion
{
	OfxPortsHost *host = [self host];
	[host setValue:@YES of:3];
	const double length = hypot(44, 10) / 100;
	OfxAssertPixel([[host renderFrame:0] pixelAtX:10 y:20], length, length, length, 1, 1e-5);
}

@end
