#import "OfxPortsHost.h"

@interface TitleTests : XCTestCase
@end

@implementation TitleTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"TitlePort")];
	host.frame = (FxRect){.right = 64, .top = 64};
	host.duration = CMTimeMake(20, 30);
	host.source = OfxFlat(0.25f, 0.25f, 0.25f, 1);
	[host setValue:@"H" of:1];
	[host setValue:@30 of:3];
	return host;
}

static float Brightest(FxGripTilePixels *pixels, FxRect in)
{
	float most = 0;
	for (NSInteger y = in.bottom; y < in.top; y++) {
		for (NSInteger x = in.left; x < in.right; x++) {
			most = MAX(most, [pixels pixelAtX:x y:y].x);
		}
	}
	return most;
}

static const FxRect kWhole = {.right = 64, .top = 64};

- (void)testTheTextIsAtItsPoint
{
	OfxPortsHost *host = [self host];
	XCTAssertGreaterThan(Brightest([host renderFrame:10], kWhole), 0.9f);
	OfxAssertPixel([[host renderFrame:10] pixelAtX:2 y:2], 0.25, 0.25, 0.25, 1, 1e-4);
	// The far side shows the source.
	[host setValue:@[ @0.25, @0.25 ] of:2];
	FxGripTilePixels *pixels = [host renderFrame:10];
	XCTAssertGreaterThan(Brightest(pixels, (FxRect){.right = 32, .top = 32}), 0.9f);
	XCTAssertEqualWithAccuracy(Brightest(pixels, (FxRect){.left = 40, .bottom = 40, .right = 64, .top = 64}), 0.25f, 1e-4);
}

- (void)testTheTextKeepsItsPartOfAHalfSizeTile
{
	OfxPortsHost *host = [self host];
	[host setValue:@[ @0.75, @0.25 ] of:2];
	host.scale = 0.5;
	FxGripTilePixels *pixels = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 16, .right = 32, .top = 32}];
	XCTAssertGreaterThan(Brightest(pixels, (FxRect){.left = 16, .right = 32, .top = 16}), 0.9f);
	XCTAssertEqualWithAccuracy(Brightest(pixels, (FxRect){.left = 16, .bottom = 20, .right = 32, .top = 32}), 0.25f, 1e-4);
}

- (void)testColorAndOpacity
{
	OfxPortsHost *host = [self host];
	[host setValue:@200 of:3];
	[host setValue:@"\\u2588" of:1];
	[host setValue:@[ @1, @0, @0, @1 ] of:4];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:32 y:32], 1, 0, 0, 1, 0.01);
	[host setValue:@0.5 of:5];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:32 y:32], 0.625, 0.125, 0.125, 1, 0.01);
}

- (void)testTheFadeIsOverTheClip
{
	OfxPortsHost *host = [self host];
	XCTAssertTrue([host.effect parameterClicked:6]);
	NSMutableArray<NSNumber *> *frames = [NSMutableArray array];
	for (NSValue *time in [host keyTimesOf:5]) {
		[frames addObject:@(lround(CMTimeGetSeconds(time.CMTimeValue) * 30))];
	}
	XCTAssertEqualObjects(frames, (@[ @0, @2, @18, @20 ]));
	XCTAssertEqualWithAccuracy(Brightest([host renderFrame:0], kWhole), 0.25f, 1e-4);
	XCTAssertEqualWithAccuracy(Brightest([host renderFrame:1], kWhole), 0.625f, 0.02);
	XCTAssertGreaterThan(Brightest([host renderFrame:10], kWhole), 0.9f);
	XCTAssertTrue([host.effect parameterClicked:7]);
	XCTAssertEqual([host keyTimesOf:5].count, 0);
	XCTAssertGreaterThan(Brightest([host renderFrame:0], kWhole), 0.9f);
}

@end
