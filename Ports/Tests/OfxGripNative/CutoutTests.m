#import "OfxPortsHost.h"

@interface CutoutTests : XCTestCase
@end

@implementation CutoutTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"CutoutPort")];
	host.frame = (FxRect){.right = 64, .top = 64};
	host.source = OfxFlat(1, 1, 1, 1);
	const CGPoint corners[] = { {0.25, 0.25}, {0.75, 0.25}, {0.75, 0.75}, {0.25, 0.75} };
	[host setValue:[FxGripPathData pathWithLocations:corners count:4 closed:YES] of:1];
	return host;
}

- (FxGripOnScreenControl *)controlOf:(OfxPortsHost *)host
{
	FxGripOnScreenControl *control = [[NSClassFromString(@"CutoutControlPort") alloc] initWithAPIManager:host];
	host.reader = control;
	return control;
}

static float Alpha(FxGripTilePixels *pixels, NSInteger x, NSInteger y)
{
	return [pixels pixelAtX:x y:y].w;
}

- (void)testTheDefaultPath
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"CutoutPort")];
	FxGripPathData *path = [host valueOf:1];
	XCTAssertEqualObjects(path.class, FxGripPathData.class);
	XCTAssertEqual(path.vertexCount, 4);
	XCTAssertTrue(path.closed);
	XCTAssertEqualWithAccuracy([path locationAtIndex:2].x * 1920, 500, 1e-6);
	XCTAssertEqualWithAccuracy([path locationAtIndex:2].y * 1080, 400, 1e-6);
	NSData *data = [NSKeyedArchiver archivedDataWithRootObject:path requiringSecureCoding:YES error:NULL];
	XCTAssertNotNil([NSKeyedUnarchiver unarchivedObjectOfClasses:[host.effect classesForCustomParameterID:1] fromData:data error:NULL]);
}

- (void)testInsideAndOutside
{
	OfxPortsHost *host = [self host];
	FxGripTilePixels *pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:32 y:32], 1, 1, 1, 1, 1e-4);
	OfxAssertPixel([pixels pixelAtX:8 y:8], 0, 0, 0, 0, 1e-4);
	XCTAssertEqual(Alpha(pixels, 16, 16), 1);
	XCTAssertEqual(Alpha(pixels, 15, 16), 0);
	XCTAssertEqual(Alpha(pixels, 47, 47), 1);
	XCTAssertEqual(Alpha(pixels, 48, 47), 0);
}

- (void)testTheEdgeHasFourSamples
{
	// The left edge is at 16.5, so half the samples of column 16 are inside.
	OfxPortsHost *host = [self host];
	const CGPoint corners[] = { {16.5 / 64, 0.25}, {0.75, 0.25}, {0.75, 0.75}, {16.5 / 64, 0.75} };
	[host setValue:[FxGripPathData pathWithLocations:corners count:4 closed:YES] of:1];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:16 y:32], 0.5, 0.5, 0.5, 0.5, 1e-4);
}

- (void)testAPartOfAHalfSizePicture
{
	OfxPortsHost *host = [self host];
	host.scale = 0.5;
	FxGripTilePixels *pixels = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 4, .bottom = 6, .right = 28, .top = 20}];
	XCTAssertEqual(Alpha(pixels, 8, 8), 1);
	XCTAssertEqual(Alpha(pixels, 7, 8), 0);
	XCTAssertEqual(Alpha(pixels, 8, 7), 0);
	XCTAssertEqual(Alpha(pixels, 23, 19), 1);
	XCTAssertEqual(Alpha(pixels, 24, 19), 0);
}

- (void)testNothingWithoutAPath
{
	OfxPortsHost *host = [self host];
	[host setValue:[FxGripPathData emptyPathClosed:YES] of:1];
	XCTAssertEqual(Alpha([host renderFrame:0], 32, 32), 0);
}

- (void)testTheControlMovesAndAddsPoints
{
	OfxPortsHost *host = [self host];
	FxGripOnScreenControl *control = [self controlOf:host];
	[host drag:control from:CGPointMake(16, 16) to:CGPointMake(2, 2)];
	XCTAssertEqual(Alpha([host renderFrame:0], 8, 8), 1);
	// A press on the outline adds a point, and the drag moves it alone.
	[host drag:control from:CGPointMake(48, 32) to:CGPointMake(60, 32)];
	FxGripPathData *path = [host valueOf:1];
	XCTAssertEqual(path.vertexCount, 5);
	XCTAssertEqualWithAccuracy([path locationAtIndex:2].x, 60.0 / 64, 1e-6);
	XCTAssertEqualWithAccuracy([path locationAtIndex:2].y, 0.5, 1e-6);
	XCTAssertEqualWithAccuracy([path locationAtIndex:0].x, 2.0 / 64, 1e-6);
	XCTAssertEqual(Alpha([host renderFrame:0], 54, 32), 1);
	XCTAssertEqual(Alpha([host renderFrame:0], 8, 8), 1);
	// The Delete key removes the new point, which is still selected.
	BOOL update = NO, handled = NO;
	[control keyDownAtPositionX:60 positionY:32 keyPressed:127 modifiers:0 forceUpdate:&update didHandle:&handled atTime:kCMTimeZero];
	XCTAssertTrue(handled);
	XCTAssertEqual([(FxGripPathData *)[host valueOf:1] vertexCount], 4);
	XCTAssertEqualWithAccuracy([(FxGripPathData *)[host valueOf:1] locationAtIndex:0].x, 2.0 / 64, 1e-6);
}

- (void)testADoubleClickMakesACornerSmooth
{
	OfxPortsHost *host = [self host];
	FxGripOnScreenControl *control = [self controlOf:host];
	XCTAssertEqual(Alpha([host renderFrame:0], 32, 13), 0);
	[host drag:control from:CGPointMake(16, 16) to:CGPointMake(16, 16)];
	[host drag:control from:CGPointMake(16, 16) to:CGPointMake(16, 16)];
	const FxVertex corner = [(FxGripPathData *)[host valueOf:1] vertexAtIndex:0];
	XCTAssertEqual(corner.interpStyle, kFxPathStyle_Bezier);
	// The outline bulges past the corner's square now.
	FxGripTilePixels *pixels = [host renderFrame:0];
	XCTAssertGreaterThan(Alpha(pixels, 25, 15) + Alpha(pixels, 15, 25), 0);
}

@end
