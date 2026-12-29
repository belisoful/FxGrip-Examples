// Color Box and ColorGrid: parameters with a control of their own.
#import "NativeHost.h"

@interface NativeUndo : NSObject <FxUndoAPI>
@property (copy) NSArray<NSString *> *steps;
@end

@implementation NativeUndo

- (instancetype)init
{
	self = [super init];
	if (self != nil) {
		_steps = @[];
	}
	return self;
}

- (BOOL)startUndoGroup:(NSString *)name
{
	self.steps = [self.steps arrayByAddingObject:name];
	return YES;
}

- (BOOL)endUndoGroup
{
	self.steps = [self.steps arrayByAddingObject:@"end"];
	return YES;
}

@end

@interface ColorControlsTests : XCTestCase
@end

@implementation ColorControlsTests

- (NSView *)viewOf:(UInt32)parameterID host:(NativeHost *)host window:(NSWindow *_Nonnull *)window
{
	NSView<FxGripCustomViewDataDelegate> *view = (id)[host.effect createViewForParameterID:parameterID];
	XCTAssertNotNil(view);
	*window = [[NSWindow alloc] initWithContentRect:view.frame styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:YES];
	(*window).releasedWhenClosed = NO;
	(*window).contentView = view;
	return view;
}

- (NSEvent *)event:(NSEventType)type at:(NSPoint)point window:(NSWindow *)window
{
	return [NSEvent mouseEventWithType:type location:point modifierFlags:0 timestamp:0 windowNumber:window.windowNumber context:nil eventNumber:0 clickCount:1 pressure:1];
}

- (void)testTheBoxTintsWithItsPick
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"ColorBoxPort")];
	XCTAssertTrue([host flagsOf:1] & kFxParameterFlag_CUSTOM_UI);
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(0.1f, 0.2f, 0.4f, 0.5f);
	};
	// A new box is black.
	NativeAssertPixel([[host renderFrame:0] pixelAtX:3 y:3], simd_make_float4(0.05f, 0.1f, 0.2f, 0.5f), 1e-6, @"black");

	NSWindow *window = nil;
	NSView *view = [self viewOf:1 host:host window:&window];
	XCTAssertTrue(NSEqualSizes(view.frame.size, NSMakeSize(150, 150)));
	[view mouseDown:[self event:NSEventTypeLeftMouseDown at:NSMakePoint(10, 10) window:window]];
	// 90 from the left and 120 from the top.
	[view mouseDragged:[self event:NSEventTypeLeftMouseDragged at:NSMakePoint(90, 30) window:window]];
	[view mouseUp:[self event:NSEventTypeLeftMouseUp at:NSMakePoint(90, 30) window:window]];
	// Red 0.6, blue 0.8, green 1.4 - 1.
	NativeAssertPixel([[host renderFrame:0] pixelAtX:3 y:3], simd_make_float4(0.2f, 0.2f, 0.4f, 0.5f), 1e-6, @"picked");
	[view mouseDragged:[self event:NSEventTypeLeftMouseDragged at:NSMakePoint(500, 500) window:window]];
	NativeAssertPixel([[host renderFrame:0] pixelAtX:3 y:3], simd_make_float4(0.3f, 0.1f, 0.2f, 0.5f), 1e-6, @"upper right corner");
}

// The host changes the value by itself when the user opens a project or takes a step back.
- (void)testTheControlsShowTheValueOfTheProject
{
	NativeHost *box = [NativeHost hostWithEffect:NSClassFromString(@"ColorBoxPort")];
	[box setValue:[FxGripInterpolatingDictionary dictionaryWithDictionary:@{@"x" : @0.6, @"y" : @0.8}] of:1];
	NSWindow *window = nil;
	NSView *view = [self viewOf:1 host:box window:&window];
	[self waitForMainQueue];
	XCTAssertEqualObjects([view valueForKey:@"pick"], (@{@"x" : @0.6, @"y" : @0.8}));
	[box changeValue:[FxGripInterpolatingDictionary dictionaryWithDictionary:@{@"x" : @0.1, @"y" : @0.2}] of:1];
	[self waitForMainQueue];
	XCTAssertEqualObjects([view valueForKey:@"pick"], (@{@"x" : @0.1, @"y" : @0.2}));

	NativeHost *grid = [NativeHost hostWithEffect:NSClassFromString(@"ColorGridPort")];
	NSWindow *other = nil;
	NSView *wells = [self viewOf:1 host:grid window:&other];
	NSMutableArray *cells = [NSMutableArray array];
	for (int i = 0; i < 9; i++) {
		[cells addObject:@[ @(i / 10.0), @0.5, @0.25 ]];
	}
	[grid changeValue:[FxGripInterpolatingDictionary dictionaryWithDictionary:@{@"cells" : cells}] of:1];
	[self waitForMainQueue];
	for (NSColorWell *well in wells.subviews) {
		XCTAssertEqualWithAccuracy([well.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace].redComponent, well.tag / 10.0, 1e-6);
	}
}

- (void)waitForMainQueue
{
	XCTestExpectation *ran = [self expectationWithDescription:@"main queue"];
	dispatch_async(dispatch_get_main_queue(), ^{ [ran fulfill]; });
	[self waitForExpectations:@[ ran ] timeout:10];
}

// One drag is one step of Undo, and so is one edit in the color panel.
- (void)testAnEditIsOneUndoStep
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"ColorBoxPort")];
	NativeUndo *undo = [[NativeUndo alloc] init];
	[host setAPI:undo forProtocol:@protocol(FxUndoAPI)];
	NSWindow *window = nil;
	NSView *view = [self viewOf:1 host:host window:&window];
	[view mouseDown:[self event:NSEventTypeLeftMouseDown at:NSMakePoint(10, 10) window:window]];
	[view mouseDragged:[self event:NSEventTypeLeftMouseDragged at:NSMakePoint(20, 20) window:window]];
	[view mouseDragged:[self event:NSEventTypeLeftMouseDragged at:NSMakePoint(30, 30) window:window]];
	XCTAssertEqualObjects(undo.steps, @[ @"Color Box" ]);
	[view mouseUp:[self event:NSEventTypeLeftMouseUp at:NSMakePoint(30, 30) window:window]];
	XCTAssertEqualObjects(undo.steps, (@[ @"Color Box", @"end" ]));

	NativeHost *grid = [NativeHost hostWithEffect:NSClassFromString(@"ColorGridPort")];
	undo.steps = @[];
	[grid setAPI:undo forProtocol:@protocol(FxUndoAPI)];
	NSWindow *other = nil;
	NSColorWell *well = [self viewOf:1 host:grid window:&other].subviews.firstObject;
	for (int i = 0; i < 3; i++) {
		well.color = [NSColor colorWithSRGBRed:i / 4.0 green:0 blue:0 alpha:1];
		[well sendAction:well.action to:well.target];
	}
	[well deactivate];
	XCTAssertEqualObjects(undo.steps, (@[ @"Color Grid", @"end" ]));
}

- (void)testAPickAnimates
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"ColorBoxPort")];
	FxGripInterpolatingDictionary *left = [FxGripInterpolatingDictionary dictionaryWithDictionary:@{@"x" : @0.2, @"y" : @0.0}];
	FxGripInterpolatingDictionary *right = [FxGripInterpolatingDictionary dictionaryWithDictionary:@{@"x" : @0.6, @"y" : @0.4}];
	[host animate:1 with:^id(CMTime time) { return [left interpolateBetween:right withWeight:CMTimeGetSeconds(time)]; }];
	host.source = ^simd_float4(NSInteger x, NSInteger y) { return simd_make_float4(0, 0, 0, 1); };
	NativeAssertPixel([[host renderAtTime:CMTimeMake(1, 4)] pixelAtX:3 y:3], simd_make_float4(0.15f, 0.2f, 0.05f, 1), 1e-6, @"a quarter");
}

- (void)testTheGridTintsNineParts
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"ColorGridPort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) { return simd_make_float4(0, 0, 0, 0.5f); };
	FxGripTilePixels *pixels = [host renderFrame:0];
	// x * 3 / 64 changes at 22 and 43. The rows of 16 count from the top.
	NativeAssertPixel([pixels pixelAtX:0 y:47], simd_make_float4(0, 0.25f, 0.25f, 0.5f), 1e-6, @"cell 0");
	NativeAssertPixel([pixels pixelAtX:21 y:32], simd_make_float4(0, 0.25f, 0.25f, 0.5f), 1e-6, @"cell 0");
	NativeAssertPixel([pixels pixelAtX:22 y:32], simd_make_float4(0.03125f, 0.21875f, 0, 0.5f), 1e-6, @"cell 1");
	NativeAssertPixel([pixels pixelAtX:43 y:31], simd_make_float4(0.15625f, 0.09375f, 0, 0.5f), 1e-6, @"cell 5");
	NativeAssertPixel([pixels pixelAtX:63 y:0], simd_make_float4(0.25f, 0, 0.25f, 0.5f), 1e-6, @"cell 8");
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:NativeRect(20, 4, 32, 16)];
	// 21 * 3 / 32 is 1 and 22 * 3 / 32 is 2.
	NativeAssertPixel([part pixelAtX:21 y:15], simd_make_float4(0.125f, 0.125f, 0.25f, 0.5f), 1e-6, @"cell 4");
	NativeAssertPixel([part pixelAtX:22 y:7], simd_make_float4(0.25f, 0, 0.25f, 0.5f), 1e-6, @"cell 8");
}

- (void)testAWellChangesItsCell
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"ColorGridPort")];
	host.source = ^simd_float4(NSInteger x, NSInteger y) { return simd_make_float4(0, 0, 0, 1); };
	NSWindow *window = nil;
	NSView *view = [self viewOf:1 host:host window:&window];
	XCTAssertEqual(view.subviews.count, 9);
	[self waitForMainQueue];
	// The well at the right end of the top row.
	NSColorWell *well = nil;
	for (NSColorWell *candidate in view.subviews) {
		const NSPoint middle = [view convertPoint:NSMakePoint(NSMidX(candidate.frame), NSMidY(candidate.frame)) toView:nil];
		if (middle.x > 150 && middle.y > 150) {
			well = candidate;
		}
	}
	XCTAssertEqualWithAccuracy([well.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace].redComponent, 0.25, 1e-6);
	well.color = [NSColor colorWithSRGBRed:0.5 green:0.25 blue:0.75 alpha:1];
	[well sendAction:well.action to:well.target];
	FxGripTilePixels *pixels = [host renderFrame:0];
	NativeAssertPixel([pixels pixelAtX:63 y:47], simd_make_float4(0.25f, 0.125f, 0.375f, 1), 1e-6, @"cell 2");
	NativeAssertPixel([pixels pixelAtX:0 y:47], simd_make_float4(0, 0.5f, 0.5f, 1), 1e-6, @"cell 0");
}

@end
