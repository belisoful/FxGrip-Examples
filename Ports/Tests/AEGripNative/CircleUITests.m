#import "NativeHost.h"

@interface CircleUITests : XCTestCase
@end

@implementation CircleUITests

static BOOL Covers(double x, double y, double centerX, double centerY, double radiusX, double radiusY)
{
	const double dx = (x + 0.5 - centerX) / radiusX;
	const double dy = (y + 0.5 - centerY) / radiusY;
	return dx * dx + dy * dy < 1;
}

- (NativeHost *)host
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"CircleUIPort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(0.25f, 0.125f, 0.5f, 0.5f);
	};
	[host setValue:@20 of:1];
	[host setValue:@9 of:2];
	[host setValue:@[ @0.25, @0.75 ] of:3];
	return host;
}

- (void)check:(FxGripTilePixels *)pixels scale:(double)scale
{
	const FxRect bounds = pixels.bounds;
	NSUInteger green = 0;
	for (int y = bounds.bottom; y < bounds.top; y++) {
		for (int x = bounds.left; x < bounds.right; x++) {
			const BOOL covers = Covers(x, y, 16 * scale, 36 * scale, 20 * scale, 9 * scale);
			green += covers;
			const simd_float4 expected = covers ? simd_make_float4(0, 0.5f, 0, 0.5f) : simd_make_float4(0.25f, 0.125f, 0.5f, 0.5f);
			if (simd_reduce_max(simd_abs([pixels pixelAtX:x y:y] - expected)) > 1e-6) {
				XCTFail(@"(%d, %d)", x, y);
				return;
			}
		}
	}
	XCTAssertGreaterThan(green, 0);
}

- (void)testTheEllipseIsGreen
{
	NativeHost *host = [self host];
	[self check:[host renderFrame:0] scale:1];
	[self check:[host renderAtTime:kCMTimeZero tile:NativeRect(16, 32, 48, 48)] scale:1];
	host.scale = 0.5;
	[self check:[host renderFrame:0] scale:0.5];
	[host setValue:@0 of:2];
	NativeAssertPixel([[host renderFrame:0] pixelAtX:8 y:18], simd_make_float4(0.25f, 0.125f, 0.5f, 0.5f), 0, @"no radius");
}

- (FxGripOnScreenControl *)controlOn:(NativeHost *)host
{
	NativeCanvas *canvas = [[NativeCanvas alloc] init];
	canvas.image = CGSizeMake(64, 48);
	canvas.zoom = 4;
	canvas.origin = CGPointMake(10, 20);
	[host setAPI:canvas forProtocol:@protocol(FxOnScreenControlAPI_v4)];
	return [[NSClassFromString(@"CircleUIControlPort") alloc] initWithAPIManager:(id)host];
}

- (NSInteger)drag:(FxGripOnScreenControl *)control from:(CGPoint)from to:(CGPoint)to
{
	NSInteger part = 0;
	BOOL update = NO;
	[control hitTestOSCAtMousePositionX:from.x mousePositionY:from.y activePart:&part atTime:kCMTimeZero];
	if (part != 0) {
		[control mouseDownAtPositionX:from.x positionY:from.y activePart:part modifiers:0 forceUpdate:&update atTime:kCMTimeZero];
		[control mouseDraggedAtPositionX:to.x positionY:to.y activePart:part modifiers:0 forceUpdate:&update atTime:kCMTimeZero];
		[control mouseUpAtPositionX:to.x positionY:to.y activePart:part modifiers:0 forceUpdate:&update atTime:kCMTimeZero];
	}
	return part;
}

- (void)testTheHandlesSetTheRadiiAndTheCenter
{
	NativeHost *host = [self host];
	FxGripOnScreenControl *control = [self controlOn:host];
	// The center is at (10 + 16 * 4, 20 + 36 * 4) and the right end is 20 * 4 farther.
	XCTAssertEqual([self drag:control from:CGPointMake(155, 160) to:CGPointMake(74 + 120, 300)], 3);
	XCTAssertEqualWithAccuracy([[host valueOf:1] doubleValue], 30, 1e-9);
	XCTAssertEqualWithAccuracy([[host valueOf:2] doubleValue], 9, 1e-9);
	XCTAssertEqual([self drag:control from:CGPointMake(74, 164 + 36) to:CGPointMake(0, 164 - 20)], 4);
	XCTAssertEqualWithAccuracy([[host valueOf:2] doubleValue], 5, 1e-9);
	// Away from the handles nothing is hit.
	XCTAssertEqual([self drag:control from:CGPointMake(130, 180) to:CGPointMake(0, 0)], 0);
	XCTAssertEqual([self drag:control from:CGPointMake(74, 164) to:CGPointMake(74 + 64, 164)], 2);
	XCTAssertEqualWithAccuracy([[host valueOf:3][0] doubleValue], 0.5, 1e-9);
	XCTAssertEqualWithAccuracy([[host valueOf:3][1] doubleValue], 0.75, 1e-9);
}

- (void)testTheControlDrawsItsOutlineAndHandles
{
	NativeHost *host = [self host];
	FxGripOnScreenControl *control = [self controlOn:host];
	FxImageTile *canvas = [FxImageTile stubTileWithPixelBounds:NativeRect(0, 0, 300, 240) pixelFormat:kCVPixelFormatType_128RGBAFloat device:MTLCreateSystemDefaultDevice()];
	[control drawOSCWithWidth:300 height:240 activePart:3 destinationImage:canvas atTime:kCMTimeZero];
	// The control does not wait for the graphics card.
	FxGripTilePixels *pixels = nil;
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:10];
	do {
		[NSThread sleepForTimeInterval:0.02];
		pixels = [FxGripTilePixels pixelsOfTile:canvas error:NULL];
	} while ([pixels pixelAtX:154 y:164].w == 0 && deadline.timeIntervalSinceNow > 0);
	XCTAssertGreaterThan([pixels pixelAtX:154 y:164].w, 0, @"the right handle");
	XCTAssertGreaterThan([pixels pixelAtX:74 y:200].w, 0, @"the upper handle");
	// The lower end of the outline.
	float outline = 0;
	for (int y = 126; y <= 130; y++) {
		outline = MAX(outline, [pixels pixelAtX:74 y:y].w);
	}
	XCTAssertGreaterThan(outline, 0, @"the outline");
	XCTAssertEqual([pixels pixelAtX:110 y:180].w, 0, @"inside the outline");
	XCTAssertEqual([pixels pixelAtX:250 y:60].w, 0, @"outside");
}

@end
