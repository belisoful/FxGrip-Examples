#import "OfxPortsHost.h"

@interface GainTests : XCTestCase
@end

@implementation GainTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"GainPort")];
	host.source = OfxFlat(0.4f, 0.2f, 0.6f, 0.8f);
	return host;
}

- (void)testScalesTheColorAndEachChannel
{
	OfxPortsHost *host = [self host];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:7], 0.4, 0.2, 0.6, 0.8, 1e-5);
	[host setValue:@2 of:1];
	[host setValue:@0.5 of:5];
	[host setValue:@0.25 of:7];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:7], 0.8, 0.2, 1.2, 0.2, 1e-5);
	[host setValue:@NO of:3];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:7], 0.8, 0.4, 1.2, 0.8, 1e-5);
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 4, .bottom = 4, .right = 12, .top = 12}];
	OfxAssertPixel([part pixelAtX:11 y:11], 0.8, 0.4, 1.2, 0.8, 1e-5);
}

- (void)testAnAnimatedScaleIsReadAtTheFrame
{
	OfxPortsHost *host = [self host];
	[host animate:1 with:^id(CMTime time) {
		return @(CMTimeGetSeconds(time) * 30);
	}];
	OfxAssertPixel([[host renderFrame:3] pixelAtX:5 y:7], 1.2, 0.6, 1.8, 0.8, 1e-4);
}

- (void)testTheToggleEnablesTheChannels
{
	OfxPortsHost *host = [self host];
	XCTAssertFalse([host flagsOf:4] & kFxParameterFlag_DISABLED);
	[host changeValue:@NO of:3];
	for (UInt32 channel = 4; channel <= 7; channel++) {
		XCTAssertTrue([host flagsOf:channel] & kFxParameterFlag_DISABLED);
	}
	[host changeValue:@YES of:3];
	XCTAssertFalse([host flagsOf:7] & kFxParameterFlag_DISABLED);
}

- (void)testTheControlDrawsALineACircleAndTheName
{
	OfxPortsHost *host = [self host];
	host.frame = (FxRect){.right = 320, .top = 240};
	FxGripOnScreenControl *control = [[NSClassFromString(@"GainControlPort") alloc] initWithAPIManager:host];
	FxGripTilePixels *canvas = [host drawControl:control atTime:kCMTimeZero];
	double line = 0, circle = 0, name = 0, elsewhere = 0;
	for (NSInteger dy = -2; dy <= 2; dy++) {
		line = MAX(line, [canvas pixelAtX:50 y:50 + dy].x);
		circle = MAX(circle, [canvas pixelAtX:150 y:200 + dy].x);
		elsewhere = MAX(elsewhere, [canvas pixelAtX:150 y:150 + dy].w);
	}
	for (NSInteger y = 180; y < 200; y++) {
		for (NSInteger x = 203; x < 240; x++) {
			name = MAX(name, [canvas pixelAtX:x y:y].x);
		}
	}
	XCTAssertGreaterThan(line, 0.9);
	XCTAssertGreaterThan(circle, 0.9);
	XCTAssertGreaterThan(name, 0.5);
	XCTAssertEqual(elsewhere, 0);
}

@end
