#import "NativeHost.h"

@interface SmartyPantsTests : XCTestCase
@end

@implementation SmartyPantsTests

- (simd_float4)render:(NSString *)entry color:(simd_float4)color blend:(double)blend
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"SmartyPantsPort")];
	const NSUInteger index = [[host menuOf:1] indexOfObject:entry];
	XCTAssertNotEqual(index, NSNotFound, @"%@", entry);
	[host setValue:@(index) of:1];
	[host setValue:@(blend) of:2];
	host.source = ^simd_float4(NSInteger x, NSInteger y) { return color; };
	return [[host renderFrame:0] pixelAtX:3 y:3];
}

- (void)testChannelsOfRedGreenAndBlue
{
	const simd_float4 color = simd_make_float4(0.1f, 0.2f, 0.4f, 0.5f);    // (0.2, 0.4, 0.8)
	NativeAssertPixel([self render:@"RGB" color:color blend:0], simd_make_float4(0.4f, 0.3f, 0.1f, 0.5f), 1e-6, @"RGB");
	NativeAssertPixel([self render:@"Red" color:color blend:0], simd_make_float4(0.4f, 0.2f, 0.4f, 0.5f), 1e-6, @"Red");
	NativeAssertPixel([self render:@"Blue" color:color blend:0.25], simd_make_float4(0.1f, 0.2f, 0.175f, 0.5f), 1e-6, @"Blue");
}

- (void)testChannelsOfHueLightnessAndSaturation
{
	// Orange: hue 0.5 of 6, lightness 0.5, saturation 1.
	const simd_float4 orange = simd_make_float4(1, 0.5f, 0, 1);
	NativeAssertPixel([self render:@"Hue" color:orange blend:0], simd_make_float4(0, 1, 0.5f, 1), 1e-5, @"Hue");
	NativeAssertPixel([self render:@"Saturation" color:orange blend:0], simd_make_float4(0.5f, 0.5f, 0.5f, 1), 1e-5, @"Saturation");
	// Dark red: lightness 0.25, saturation 1. Inverted it is 0.75.
	NativeAssertPixel([self render:@"Lightness" color:simd_make_float4(0.5f, 0, 0, 1) blend:0], simd_make_float4(1, 0.5f, 0.5f, 1), 1e-5, @"Lightness");
	NativeAssertPixel([self render:@"HLS" color:simd_make_float4(0.5f, 0, 0, 1) blend:0], simd_make_float4(0.75f, 0.75f, 0.75f, 1), 1e-5, @"HLS");
	// Blue has hue 4, which goes to -1, the same as 5: violet.
	NativeAssertPixel([self render:@"Hue" color:simd_make_float4(0, 0, 1, 1) blend:0], simd_make_float4(1, 0, 1, 1), 1e-5, @"Hue of blue");
}

- (void)testChannelsOfBrightnessAndColorDifference
{
	const simd_double3 rgb = simd_make_double3(0.7, 0.2, 0.4);
	const double y = 0.299 * rgb.x + 0.587 * rgb.y + 0.114 * rgb.z;
	const double i = 0.595716 * rgb.x - 0.274453 * rgb.y - 0.321263 * rgb.z;
	const double q = 0.211456 * rgb.x - 0.522591 * rgb.y + 0.311135 * rgb.z;
	const simd_float4 color = simd_make_float4(simd_float(rgb), 1);
	simd_float4 (^back)(double, double, double) = ^(double a, double b, double c) {
		return simd_make_float4(a + 0.9563 * b + 0.6210 * c, a - 0.2721 * b - 0.6474 * c, a - 1.1070 * b + 1.7046 * c, 1);
	};
	NativeAssertPixel([self render:@"Luminance" color:color blend:0], back(1 - y, i, q), 1e-5, @"Luminance");
	NativeAssertPixel([self render:@"In Phase Chrominance" color:color blend:0], back(y, -i, q), 1e-5, @"I");
	NativeAssertPixel([self render:@"Quadrature Chrominance" color:color blend:0], back(y, i, -q), 1e-5, @"Q");
	NativeAssertPixel([self render:@"YIQ" color:color blend:0], back(1 - y, -i, -q), 1e-5, @"YIQ");
}

- (void)testAlpha
{
	NativeAssertPixel([self render:@"Alpha" color:simd_make_float4(0.1f, 0.05f, 0, 0.25f) blend:0], simd_make_float4(0.3f, 0.15f, 0, 0.75f), 1e-6, @"Alpha");
	// The color below no alpha is lost.
	NativeAssertPixel([self render:@"Alpha" color:simd_make_float4(0, 0, 0, 0) blend:1], simd_make_float4(0, 0, 0, 1), 0, @"Alpha");
}

@end
