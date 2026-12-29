#import "NativeHost.h"

@interface PortableTests : XCTestCase
@end

@implementation PortableTests

- (void)testColorsMoveTowardAndPastTheirAverage
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"PortablePort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(0.1f, 0.2f, 0.45f, 0.5f);
	};
	NativeAssertPixel([[host renderFrame:0] pixelAtX:1 y:1], simd_make_float4(0.115f, 0.205f, 0.43f, 0.5f), 1e-6, @"10");
	[host setValue:@200 of:1];
	NativeAssertPixel([[host renderFrame:0] pixelAtX:1 y:1], simd_make_float4(0.4f, 0.3f, 0.05f, 0.5f), 1e-6, @"200");
}

- (void)testTheButtonNamesTheHost
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"PortablePort")];
	[host click:2];
	NSString *text = nil;
	XCTAssertTrue([[host valueOf:3] getStringParameterValue:&text]);
	XCTAssertTrue([text hasPrefix:@"This is "] && [text hasSuffix:@"."], @"%@", text);
}

@end
