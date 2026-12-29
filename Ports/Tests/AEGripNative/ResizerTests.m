#import "NativeHost.h"

@interface ResizerTests : XCTestCase
@end

@implementation ResizerTests

- (NativeHost *)host
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"ResizerPort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return x == 0 && y == 0 ? simd_make_float4(0, 0, 0, 0) : simd_make_float4(x / 128.0f, y / 96.0f, 0, 0.5f);
	};
	[host setValue:@7 of:1];
	return host;
}

- (void)testTheBorderGrowsTheOutput
{
	NativeHost *host = [self host];
	const simd_float4 border = simd_make_float4(0.5f, 1, 1, 1);
	FxGripTilePixels *pixels = [host renderFrame:0];
	XCTAssertTrue(FxGripRectEqualToRect(host.output, NativeRect(-7, -7, 71, 55)));
	NativeAssertPixel([pixels pixelAtX:-7 y:-7], border, 0, @"corner");
	NativeAssertPixel([pixels pixelAtX:-1 y:10], border, 0, @"left");
	NativeAssertPixel([pixels pixelAtX:64 y:10], border, 0, @"right");
	NativeAssertPixel([pixels pixelAtX:0 y:0], simd_make_float4(0, 0, 0, 0), 0, @"clear, not border");
	NativeAssertPixel([pixels pixelAtX:63 y:47], simd_make_float4(63 / 128.0f, 47 / 96.0f, 0, 0.5f), 1e-6, @"image");
	// A tile that shows only the border needs no image.
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:NativeRect(-7, -7, 0, 20)];
	NativeAssertPixel([part pixelAtX:-1 y:10], border, 0, @"tile");
}

- (void)testTheBorderScalesWhenAsked
{
	NativeHost *host = [self host];
	host.scale = 0.5;
	[host renderFrame:0];
	XCTAssertTrue(FxGripRectEqualToRect(host.output, NativeRect(-3, -3, 35, 27)));
	[host setValue:@NO of:3];
	[host renderFrame:0];
	XCTAssertTrue(FxGripRectEqualToRect(host.output, NativeRect(-7, -7, 39, 31)));
}

- (void)testTheFirstLightColorsTheBorder
{
	NativeHost *host = [self host];
	NativeLight *lights = [[NativeLight alloc] init];
	lights.color = simd_make_float3(0.9f, 0.3f, 0.1f);
	[host setAPI:lights forProtocol:@protocol(FxLightingAPI_v3)];
	[host setValue:@YES of:4];
	NativeAssertPixel([[host renderFrame:0] pixelAtX:-1 y:10], simd_make_float4(0.5f, 1, 1, 1), 0, @"no light");
	lights.count = 1;
	NativeAssertPixel([[host renderFrame:0] pixelAtX:-1 y:10], simd_make_float4(0.9f, 0.3f, 0.1f, 1), 1e-6, @"light");
	[host setValue:@NO of:4];
	NativeAssertPixel([[host renderFrame:0] pixelAtX:-1 y:10], simd_make_float4(0.5f, 1, 1, 1), 0, @"off");
}

- (void)testOldProjectsKeepTheirBorder
{
	NativeHost *host = [self host];
	NSError *error = nil;
	XCTAssertTrue([host.effect upgradeFromVersion:1001 currentVersion:1002 error:&error]);
	XCTAssertEqualObjects([host valueOf:3], @YES);
	XCTAssertTrue([host.effect upgradeFromVersion:1000 currentVersion:1001 error:&error]);
	XCTAssertEqualObjects([host valueOf:3], @NO);
}

@end
