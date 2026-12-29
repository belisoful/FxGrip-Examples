#import "OfxPortsHost.h"

@interface MoveTests : XCTestCase
@end

@implementation MoveTests

// A picture that is linear in x and y, so every filter gives the value at the place it reads.
- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"MovePort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4((x + 0.5f) / 64, (y + 0.5f) / 48, 0, 1);
	};
	return host;
}

- (void)testMovesThePictureAndGrowsTheOutput
{
	OfxPortsHost *host = [self host];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:20 y:10], 20.5 / 64, 10.5 / 48, 0, 1, 1e-5);
	[host setValue:@4 of:1];
	[host setValue:@-2 of:2];
	FxGripTilePixels *pixels = [host renderFrame:0];
	OfxAssertPixel([pixels pixelAtX:20 y:10], 16.5 / 64, 12.5 / 48, 0, 1, 1e-5);
	XCTAssertGreaterThanOrEqual(pixels.bounds.right, 68);
	OfxAssertPixel([pixels pixelAtX:66 y:10], 62.5 / 64, 12.5 / 48, 0, 1, 1e-5);
	OfxAssertPixel([pixels pixelAtX:1 y:10], 0, 0, 0, 0, 1e-5);
}

- (void)testTurnsScalesAndSkewsAroundTheCenter
{
	OfxPortsHost *host = [self host];
	const double angle = M_PI / 6;
	[host setValue:@(angle) of:3];
	[host changeValue:@NO of:6];
	XCTAssertFalse([host flagsOf:5] & kFxParameterFlag_DISABLED);
	[host setValue:@1.5 of:4];
	[host setValue:@2 of:5];
	[host setValue:@0.2 of:7];
	[host setValue:@[ @0.25, @0.5 ] of:9];
	const double cx = 16, cy = 24;
	FxGripTilePixels *pixels = [host renderFrame:0];
	// A place of the source, and where the numbers send it.
	const double px = 5 * 1.5, py = -6 * 2;
	const double qx = px + 0.2 * py, qy = py;
	const double x = cx + qx * cos(angle) - qy * sin(angle), y = cy + qx * sin(angle) + qy * cos(angle);
	// The pixel around it, taken back.
	const NSInteger column = (NSInteger)floor(x), row = (NSInteger)floor(y);
	const double bx = column + 0.5 - cx, by = row + 0.5 - cy;
	const double rx = bx * cos(angle) + by * sin(angle), ry = -bx * sin(angle) + by * cos(angle);
	const double sx = cx + (rx - 0.2 * ry) / 1.5, sy = cy + ry / 2;
	XCTAssertEqualWithAccuracy(sx, cx + 5, 0.7);
	XCTAssertEqualWithAccuracy(sy, cy - 6, 0.7);
	OfxAssertPixel([pixels pixelAtX:column y:row], sx / 64, sy / 48, 0, 1, 1e-4);
}

- (void)testATurnAtHalfSizeInATile
{
	OfxPortsHost *host = [self host];
	host.scale = 0.5;
	[host setValue:@(M_PI_2) of:3];
	[host setValue:@6 of:1];
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 16, .bottom = 8, .right = 24, .top = 16}];
	// In the half-size picture the center is (16, 12), and the move is 3 to the right.
	const double bx = 20.5 - 16 - 3, by = 9.5 - 12;
	const double sx = 16 + by, sy = 12 - bx;
	// The source gives half-size pixel x the full-size value of 2x.
	OfxAssertPixel([part pixelAtX:20 y:9], (floor(sx) * 2 + 0.5) / 64, (floor(sy) * 2 + 0.5) / 48, 0, 1, 1e-4);
	XCTAssertGreaterThan(FxGripRectWidth(host.sourceTile), 0);
	XCTAssertLessThan(FxGripRectWidth(host.sourceTile), 24);
}

- (void)testTilesShowThePixelsOfTheWholePicture
{
	OfxPortsHost *host = [self host];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4((x / 4 * 7 + y / 4 * 3) % 5 / 4.0f, (x / 4 + y / 4) % 2, 0, 1);
	};
	[host setValue:@0.4 of:3];
	[host setValue:@3 of:4];
	[host setValue:@0.3 of:8];
	for (NSNumber *scale in @[ @1, @0.5, @0.25 ]) {
		host.scale = scale.doubleValue;
		FxGripTilePixels *whole = [host renderFrame:0];
		for (NSInteger left = 0; left < 64 * host.scale; left += 8) {
			for (NSInteger bottom = 0; bottom < 48 * host.scale; bottom += 8) {
				FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = (SInt32)left, .bottom = (SInt32)bottom, .right = (SInt32)left + 8, .top = (SInt32)bottom + 8}];
				float difference = 0;
				for (NSInteger y = bottom; y < bottom + 8; y++) {
					for (NSInteger x = left; x < left + 8; x++) {
						difference = MAX(difference, simd_reduce_max(simd_abs([part pixelAtX:x y:y] - [whole pixelAtX:x y:y])));
					}
				}
				XCTAssertLessThan(difference, 1e-3, @"at (%ld, %ld), scale %@", (long)left, (long)bottom, scale);
			}
		}
	}
}

- (void)testTheMaskAndTheMixKeepTheSource
{
	OfxPortsHost *host = [self host];
	[host setValue:@8 of:1];
	[host setValue:@0.5 of:13];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:30 y:10], (30.5 - 4) / 64, 10.5 / 48, 0, 1, 1e-5);
	[host setValue:@1 of:13];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return request.parameterID == 11 ? OfxFlat(0, 0, 0, 0.25f) : nil;
	};
	OfxAssertPixel([[host renderFrame:0] pixelAtX:30 y:10], (30.5 - 2) / 64, 10.5 / 48, 0, 1, 1e-5);
}

- (void)testAScaleOfZeroLeavesNothing
{
	OfxPortsHost *host = [self host];
	[host setValue:@0 of:4];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:30 y:10], 0, 0, 0, 0, 1e-5);
}

- (void)testTheControlMovesTheCenterAndTurns
{
	OfxPortsHost *host = [self host];
	host.frame = (FxRect){.right = 320, .top = 240};
	FxGripOnScreenControl *control = [[NSClassFromString(@"MoveControlPort") alloc] initWithAPIManager:host];
	XCTAssertNotNil([host drawControl:control atTime:kCMTimeZero]);
	[host drag:control from:CGPointMake(160, 120) to:CGPointMake(80, 60)];
	XCTAssertEqualWithAccuracy([[host valueOf:9][0] doubleValue], 0.25, 1e-6);
	XCTAssertEqualWithAccuracy([[host valueOf:9][1] doubleValue], 0.25, 1e-6);
	// The dial's tip is 40 pixels to the right of the center at 0.
	[host drag:control from:CGPointMake(120, 60) to:CGPointMake(80, 110)];
	XCTAssertEqualWithAccuracy([[host valueOf:3] doubleValue], M_PI_2, 1e-6);
}

@end
