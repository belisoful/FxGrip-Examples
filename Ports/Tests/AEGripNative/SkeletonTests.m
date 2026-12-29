#import "PortsHost.h"

@interface SkeletonTests : XCTestCase
@end

@implementation SkeletonTests

// What the original does with a straight, gamma-encoded color: it adds the gain in hundredths and keeps the alpha.
static simd_float4 Original(simd_float4 straight, float gain)
{
	return simd_make_float4(straight.xyz + gain / 100, straight.w);
}

- (void)testTheGainAddsLightWithinTheAlpha
{
	PortsHost *host = [PortsHost hostWithEffect:NSClassFromString(@"SkeletonPort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(0.1f, 0.2f, 0.05f, 0.5f);
	};
	[host setValue:@50 of:1];
	// The host hands out the encoding that the effect asks for, so the numbers are gamma-encoded.
	NSDictionary *properties = nil;
	XCTAssertTrue([host.effect properties:&properties error:NULL]);
	XCTAssertEqualObjects(properties[kFxPropertyKey_DesiredProcessingColorInfo], @(kFxImageColorInfo_RGB_GAMMA_VIDEO));
	const simd_float4 expected = Original(simd_make_float4(0.2f, 0.4f, 0.1f, 0.5f), 50);
	simd_float4 pixel = [[host renderFrame:3] pixelAtX:20 y:10];
	XCTAssertEqualWithAccuracy(pixel.x, expected.x * expected.w, 1e-5);
	XCTAssertEqualWithAccuracy(pixel.y, expected.y * expected.w, 1e-5);
	XCTAssertEqualWithAccuracy(pixel.z, expected.z * expected.w, 1e-5);
	XCTAssertEqualWithAccuracy(pixel.w, 0.5f, 1e-5);
}

- (void)testHalfSizeAndATileGiveTheSamePicture
{
	PortsHost *host = [PortsHost hostWithEffect:NSClassFromString(@"SkeletonPort")];
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 8, .bottom = 4, .right = 16, .top = 12}];
	XCTAssertEqual(part.width, 8);
	XCTAssertEqualWithAccuracy([part pixelAtX:10 y:6].x, 20 / 64.0f + 0.1f, 1e-5);
	XCTAssertEqualWithAccuracy([part pixelAtX:10 y:6].y, 12 / 48.0f + 0.1f, 1e-5);
}

@end
