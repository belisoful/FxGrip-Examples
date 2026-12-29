#import "NativeHost.h"

@interface SupervisorTests : XCTestCase
@end

@implementation SupervisorTests

- (BOOL)hides:(NativeHost *)host
{
	const BOOL hides = ([host flagsOf:3] & kFxParameterFlag_HIDDEN) != 0;
	XCTAssertEqual(hides, ([host flagsOf:4] & kFxParameterFlag_HIDDEN) != 0);
	XCTAssertEqual(hides, ([host flagsOf:5] & kFxParameterFlag_HIDDEN) != 0);
	return hides;
}

- (void)testTheModeChangesTheMenuTheColorAndWhatShows
{
	NativeHost *host = [NativeHost hostWithRegisteredEffect:NSClassFromString(@"SupervisorPort")];
	XCTAssertTrue([self hides:host]);
	[host changeValue:@1 of:1];
	XCTAssertFalse([self hides:host]);
	XCTAssertEqualObjects([host menuOf:2], (@[ @"Pistachio", @"Blueberry", @"Licorice", @"Lemon" ]));
	XCTAssertEqualObjects([host valueOf:3], (@[ @0.6, @0.8, @0.45, @1 ]));
	[host changeValue:@3 of:2];
	XCTAssertEqualObjects([host valueOf:3], (@[ @1, @0.95, @0.4, @1 ]));
	[host changeValue:@0 of:1];
	XCTAssertTrue([self hides:host]);
	XCTAssertEqualObjects([host valueOf:2], @0);
	XCTAssertEqualObjects([host menuOf:2], (@[ @"Chocolate", @"Strawberry", @"Sherbet" ]));
	XCTAssertEqualObjects([host valueOf:3], (@[ @0.35, @0.2, @0.1, @1 ]));
}

- (void)testAReopenedProjectKeepsTheAdvancedMenu
{
	NativeHost *host = [NativeHost hostWithRegisteredEffect:NSClassFromString(@"SupervisorPort")];
	[host changeValue:@1 of:1];
	NSMutableDictionary<NSNumber *, id> *saved = [NSMutableDictionary dictionary];
	for (NSNumber *parameterID in @[ @1, @2, @3, @(kFxParameterId_ParameterData), @(kFxParameterId_InstanceMeta) ]) {
		saved[parameterID] = [host valueOf:parameterID.unsignedIntValue];
	}
	NativeHost *reopened = [NativeHost hostWithRegisteredEffect:NSClassFromString(@"SupervisorPort") saved:saved];
	XCTestExpectation *ran = [self expectationWithDescription:@"main queue"];
	dispatch_async(dispatch_get_main_queue(), ^{ [ran fulfill]; });
	[self waitForExpectations:@[ ran ] timeout:10];
	XCTAssertEqualObjects([reopened menuOf:2], (@[ @"Pistachio", @"Blueberry", @"Licorice", @"Lemon" ]));
	[reopened changeValue:@1 of:2];
	XCTAssertEqualObjects([reopened valueOf:3], (@[ @0.3, @0.35, @0.7, @1 ]));
}

- (void)testTheCheckboxSetsTheAmountAndSpringsBack
{
	NativeHost *host = [NativeHost hostWithRegisteredEffect:NSClassFromString(@"SupervisorPort")];
	XCTAssertEqualObjects([host valueOf:4], @28);
	[host changeValue:@YES of:5];
	XCTAssertEqualObjects([host valueOf:4], @50);
	XCTAssertEqualObjects([host valueOf:5], @NO);
}

- (void)testThePictureIsAnOpaqueEvenMixture
{
	NativeHost *host = [NativeHost hostWithRegisteredEffect:NSClassFromString(@"SupervisorPort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return x == 0 ? simd_make_float4(0, 0, 0, 0) : simd_make_float4(0.1f, 0.2f, 0.4f, 0.5f);
	};
	[host changeValue:@2 of:2];
	FxGripTilePixels *pixels = [host renderFrame:0];
	NativeAssertPixel([pixels pixelAtX:4 y:4], simd_make_float4(0.6f, 0.525f, 0.55f, 1), 1e-6, @"mixture");
	NativeAssertPixel([pixels pixelAtX:0 y:4], simd_make_float4(0.5f, 0.325f, 0.15f, 1), 1e-6, @"clear");
}

@end
