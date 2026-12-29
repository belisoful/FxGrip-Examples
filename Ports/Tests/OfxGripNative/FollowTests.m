#import "OfxPortsHost.h"

@interface FollowTests : XCTestCase
@end

@implementation FollowTests

static const NSInteger kFrame = 256;
static const NSInteger kObject = 48;

static CGPoint ObjectAt(NSInteger frame)
{
	return CGPointMake(40 + 6 * frame, 140 + 4 * frame);
}

// A checkered square that goes 6 pixels to the right and 4 up each frame.
- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"FollowPort")];
	host.frame = (FxRect){.right = kFrame, .top = kFrame};
	host.duration = CMTimeMake(7, 30);
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		const CGPoint corner = ObjectAt(lround(CMTimeGetSeconds(request.requestTime) * 30));
		return ^simd_float4(NSInteger x, NSInteger y) {
			const NSInteger right = x - (NSInteger)corner.x, up = y - (NSInteger)corner.y;
			const BOOL in = right >= 0 && right < kObject && up >= 0 && up < kObject;
			const float shade = in ? ((right / 12 + up / 12) % 2 == 0 ? 0.95f : 0.6f) : 0.2f;
			return simd_make_float4(shade, shade, shade, 1);
		};
	};
	[host setValue:@[ @(40.0 / kFrame), @(140.0 / kFrame) ] of:2];
	[host setValue:@[ @((40.0 + kObject) / kFrame), @((140.0 + kObject) / kFrame) ] of:3];
	return host;
}

- (void)testTheLightStaysOnTheObject
{
	OfxPortsHost *host = [self host];
	XCTAssertTrue([host.effect parameterClicked:5]);
	XCTAssertGreaterThanOrEqual([host keyTimesOf:4].count, 6);
	for (int32_t frame = 0; frame < 7; frame++) {
		NSArray<NSNumber *> *center = [host keyedValueOf:4 atTime:CMTimeMake(frame, 30)];
		XCTAssertEqualWithAccuracy(center[0].doubleValue * kFrame, ObjectAt(frame).x + kObject / 2.0, 8, @"frame %d", frame);
		XCTAssertEqualWithAccuracy(center[1].doubleValue * kFrame, ObjectAt(frame).y + kObject / 2.0, 8, @"frame %d", frame);
	}
	FxGripTilePixels *last = [host renderFrame:6];
	OfxAssertPixel([last pixelAtX:10 y:10], 0.05, 0.05, 0.05, 1, 1e-4);
	XCTAssertGreaterThan([last pixelAtX:(NSInteger)ObjectAt(6).x + kObject / 2 y:(NSInteger)ObjectAt(6).y + kObject / 2].x, 0.5f);
}

- (void)testTheLightHasTheRegionsSize
{
	OfxPortsHost *host = [self host];
	host.sourceForRequest = nil;
	host.source = OfxFlat(0.8f, 0.4f, 0.2f, 0.8f);
	[host setValue:@[ @0.5, @0.25 ] of:4];
	FxGripTilePixels *pixels = [host renderFrame:0];
	// The light is from (104, 40) to (152, 88).
	OfxAssertPixel([pixels pixelAtX:104 y:40], 0.8, 0.4, 0.2, 0.8, 1e-4);
	OfxAssertPixel([pixels pixelAtX:151 y:87], 0.8, 0.4, 0.2, 0.8, 1e-4);
	OfxAssertPixel([pixels pixelAtX:103 y:40], 0.2, 0.1, 0.05, 0.8, 1e-4);
	OfxAssertPixel([pixels pixelAtX:151 y:88], 0.2, 0.1, 0.05, 0.8, 1e-4);
	[host setValue:@0.5 of:6];
	host.scale = 0.5;
	pixels = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 40, .bottom = 10, .right = 90, .top = 60}];
	OfxAssertPixel([pixels pixelAtX:52 y:20], 0.8, 0.4, 0.2, 0.8, 1e-4);
	OfxAssertPixel([pixels pixelAtX:51 y:20], 0.4, 0.2, 0.1, 0.8, 1e-4);
	OfxAssertPixel([pixels pixelAtX:75 y:44], 0.4, 0.2, 0.1, 0.8, 1e-4);
}

- (void)testTheControlMovesTheRegion
{
	OfxPortsHost *host = [self host];
	FxGripOnScreenControl *control = [[NSClassFromString(@"FollowControlPort") alloc] initWithAPIManager:host];
	[host drag:control from:CGPointMake(40, 140) to:CGPointMake(20, 130)];
	XCTAssertEqualWithAccuracy([[host valueOf:2][0] doubleValue] * kFrame, 20, 0.01);
	XCTAssertEqualWithAccuracy([[host valueOf:2][1] doubleValue] * kFrame, 130, 0.01);
	XCTAssertEqualWithAccuracy([[host valueOf:3][0] doubleValue] * kFrame, 88, 0.01);
	XCTAssertNotNil([host drawControl:control atTime:kCMTimeZero]);
}

- (void)testTheOptionsAreInTheInspector
{
	OfxPortsHost *host = [self host];
	XCTAssertTrue([[host.effect createViewForParameterID:1] isKindOfClass:NSClassFromString(@"FxGripObjectTrackerView")]);
	FxGripObjectTrackerData *data = [host valueOf:1];
	XCTAssertEqual(data.centerParameterID, 4);
	XCTAssertEqual(data.lowerLeftParameterID, 2);
}

@end
