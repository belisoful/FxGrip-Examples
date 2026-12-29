// Checkout and Transformer read an image well.
#import "NativeHost.h"

@interface SecondImageTests : XCTestCase
@end

@implementation SecondImageTests

static simd_float4 FirstPicture(NSInteger x, NSInteger y)
{
	const float alpha = x % 4 == 0 ? 0.5f : 1;
	return simd_make_float4(simd_make_float3(x / 64.0f, y / 48.0f, 0.25f) * alpha, alpha);
}

static simd_float4 SecondPicture(NSInteger x, NSInteger y)
{
	return simd_make_float4(simd_make_float3(0.9f - x / 40.0f, 0.1f, y / 30.0f) * 0.75f, 0.75f);
}

- (NativeHost *)host:(NSString *)name well:(FxRect)bounds
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(name)];
	host.boundsForRequest = ^FxRect(FxImageTileRequest *request) {
		return request.parameterID == 0 ? NativeRect(0, 0, 64, 48) : bounds;
	};
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		const float frame = CMTimeGetSeconds(request.requestTime) * 30;
		return request.parameterID == 0 ? ^(NSInteger x, NSInteger y) { return FirstPicture(x, y) + simd_make_float4(0, 0, frame / 100, 0); }
										: ^(NSInteger x, NSInteger y) { return SecondPicture(x, y) + simd_make_float4(0, 0, frame / 100, 0); };
	};
	return host;
}

- (void)testCheckoutShowsTheWellAtAnotherTimeAbove
{
	NativeHost *host = [self host:@"CheckoutPort" well:NativeRect(0, 0, 32, 20)];
	[host setValue:@-3 of:1];
	FxGripTilePixels *pixels = [host renderFrame:10];
	XCTAssertTrue(FxGripRectEqualToRect(host.output, NativeRect(0, 0, 64, 48)));
	// The lower half is the clip now.
	NativeAssertPixel([pixels pixelAtX:9 y:23], FirstPicture(9, 23) + simd_make_float4(0, 0, 0.1f, 0), 1e-6, @"below");
	// The well's upper left corner is the frame's: its row 19 is the frame's row 47.
	NativeAssertPixel([pixels pixelAtX:9 y:40], SecondPicture(9, 12) + simd_make_float4(0, 0, 0.07f, 0), 1e-6, @"above");
	NativeAssertPixel([pixels pixelAtX:40 y:40], simd_make_float4(0, 0, 0, 0), 0, @"beside the well's image");
	NativeAssertPixel([pixels pixelAtX:9 y:25], simd_make_float4(0, 0, 0, 0), 0, @"below the well's image");
}

- (void)testCheckoutWithoutAWellShowsTheClipThen
{
	NativeHost *host = [self host:@"CheckoutPort" well:NativeRect(0, 0, 0, 0)];
	[host setValue:@5 of:1];
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:CMTimeMake(10, 30) tile:NativeRect(4, 8, 20, 20)];
	NativeAssertPixel([part pixelAtX:9 y:11], FirstPicture(18, 22) + simd_make_float4(0, 0, 0.1f, 0), 1e-6, @"below");
	NativeAssertPixel([part pixelAtX:9 y:12], FirstPicture(18, 24) + simd_make_float4(0, 0, 0.15f, 0), 1e-6, @"above");
}

- (void)testCheckoutHasItsText
{
	NativeHost *host = [self host:@"CheckoutPort" well:NativeRect(0, 0, 0, 0)];
	XCTAssertEqualObjects([host nameOf:3], @"More...");
	[host click:3];
	NSString *text = nil;
	XCTAssertTrue([[host valueOf:4] getStringParameterValue:&text]);
	XCTAssertEqualObjects(text, @"An effect can open a window of its own here.");
}

static simd_float4 Transformed(simd_float4 first, simd_float4 second, simd_float3 color, float colorBlend, float layerBlend)
{
	const simd_float3 mixed = first.xyz / first.w * (1 - colorBlend) + color * colorBlend;
	const simd_float3 over = second.w > 0 ? second.xyz / second.w : simd_make_float3(0, 0, 0);
	const float amount = layerBlend * second.w;
	return simd_make_float4((mixed * (1 - amount) + simd_abs(mixed - over) * amount) * first.w, first.w);
}

- (void)testTransformerLaysTheWellOverTheMiddle
{
	NativeHost *host = [self host:@"TransformerPort" well:NativeRect(0, 0, 31, 21)];
	[host setValue:@0.3 of:1];
	[host setValue:@0.8 of:4];
	const simd_float3 color = simd_make_float3(0.5f, 1, 1);
	FxGripTilePixels *pixels = [host renderFrame:0];
	XCTAssertTrue(FxGripRectEqualToRect(host.output, NativeRect(0, 0, 64, 48)));
	// 33 columns are left, and 16 of them are left of the image. 27 rows are left, and 13 of them are above.
	NativeAssertPixel([pixels pixelAtX:20 y:30], Transformed(FirstPicture(20, 30), SecondPicture(4, 16), color, 0.3f, 0.8f), 1e-5, @"inside");
	NativeAssertPixel([pixels pixelAtX:16 y:34], Transformed(FirstPicture(16, 34), SecondPicture(0, 20), color, 0.3f, 0.8f), 1e-5, @"corner");
	NativeAssertPixel([pixels pixelAtX:15 y:34], Transformed(FirstPicture(15, 34), simd_make_float4(0, 0, 0, 0), color, 0.3f, 0.8f), 1e-5, @"outside");
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:NativeRect(0, 0, 20, 20)];
	NativeAssertPixel([part pixelAtX:18 y:15], [pixels pixelAtX:18 y:15], 0, @"tile");
	NativeAssertPixel([part pixelAtX:2 y:2], [pixels pixelAtX:2 y:2], 0, @"tile");
}

- (void)testTransformerCutsALargerWellAndAnEmptyOneIsTheClip
{
	const simd_float3 color = simd_make_float3(0.5f, 1, 1);
	NativeHost *host = [self host:@"TransformerPort" well:NativeRect(0, 0, 80, 60)];
	FxGripTilePixels *pixels = [host renderFrame:0];
	XCTAssertTrue(FxGripRectEqualToRect(host.output, NativeRect(0, 0, 64, 48)));
	NativeAssertPixel([pixels pixelAtX:5 y:7], Transformed(FirstPicture(5, 7), SecondPicture(13, 13), color, 0.5f, 1), 1e-5, @"larger");

	host = [self host:@"TransformerPort" well:NativeRect(0, 0, 0, 0)];
	host.scale = 0.5;
	NativeAssertPixel([[host renderFrame:0] pixelAtX:8 y:7], Transformed(FirstPicture(16, 14), FirstPicture(16, 14), color, 0.5f, 1), 1e-5, @"the clip");
}

@end
