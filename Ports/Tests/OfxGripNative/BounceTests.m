#import "OfxPortsHost.h"

@interface BounceTests : XCTestCase
@end

@implementation BounceTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"BouncePort")];
	host.hasSpace = YES;
	host.frame = (FxRect){.right = 320, .top = 200};
	host.duration = CMTimeMake(100, 1);
	host.source = OfxFlat(0, 0, 0.5f, 1);
	[host.effect pluginInstanceAddedToDocument];
	return host;
}

// The square's center over the picture's, in heights of the picture. The square is nearer to the camera
// than the picture, which enlarges it by 1.5 / 1.4.
static double HeightOf(FxGripTilePixels *pixels)
{
	double sum = 0;
	NSUInteger count = 0;
	for (NSInteger y = 0; y < (NSInteger)pixels.height; y++) {
		if ([pixels pixelAtX:(NSInteger)pixels.width / 2 y:y].x > 0.5f) {
			sum += y + 0.5;
			count++;
		}
	}
	return count == 0 ? NAN : (sum / count / pixels.height - 0.5) * 1.4 / 1.5;
}

- (void)testTheSquareFallsAsAStoneDoes
{
	OfxPortsHost *host = [self host];
	for (NSNumber *frame in @[ @15, @20, @25 ]) {
		const double t = frame.doubleValue / 30;
		XCTAssertEqualWithAccuracy(HeightOf([host renderFrame:frame.integerValue]), 0.5 - t * t, 0.03, @"%@", frame);
	}
	FxGripTilePixels *pixels = [host renderFrame:20];
	const NSInteger y = (NSInteger)((0.5 + HeightOf(pixels) * 1.5 / 1.4) * 200);
	OfxAssertPixel([pixels pixelAtX:160 y:y], 1, 0.5, 0, 1, 0.01);
	OfxAssertPixel([pixels pixelAtX:20 y:y], 0, 0, 0.5, 1, 0.01);
}

- (void)testTheSquareBouncesToAPartOfItsHeight
{
	OfxPortsHost *host = [self host];
	// It lands after sqrt(0.8) s, and is at its next highest place 0.8 times that later.
	const NSInteger top = lround(sqrt(0.8) * 1.8 * 30);
	XCTAssertEqualWithAccuracy(HeightOf([host renderFrame:top]), -0.3 + 0.8 * 0.8 * 0.8, 0.05);
	[host setValue:@0 of:2];
	XCTAssertEqualWithAccuracy(HeightOf([host renderFrame:top]), -0.3, 0.02);
}

- (void)testFramesInAnyOrderShowOneFall
{
	OfxPortsHost *forward = [self host], *backward = [self host];
	NSMutableArray<NSNumber *> *heights = [NSMutableArray array];
	for (NSInteger frame = 12; frame <= 60; frame += 6) {
		[heights addObject:@(HeightOf([forward renderFrame:frame]))];
	}
	for (NSInteger i = (NSInteger)heights.count - 1; i >= 0; i--) {
		XCTAssertEqualWithAccuracy(HeightOf([backward renderFrame:12 + 6 * i]), heights[(NSUInteger)i].doubleValue, 1e-6);
	}
	XCTAssertGreaterThan(heights[0].doubleValue - heights[2].doubleValue, 0.1);
}

- (void)testAnotherGravityMakesAnotherFall
{
	OfxPortsHost *host = [self host];
	[host renderFrame:20];
	[host setValue:@1 of:1];
	const double t = 20 / 30.0;
	XCTAssertEqualWithAccuracy(HeightOf([host renderFrame:20]), 0.5 - t * t / 2, 0.03);
}

- (void)testAHalfSizeRenderShowsTheSameFall
{
	OfxPortsHost *host = [self host];
	const double whole = HeightOf([host renderFrame:22]);
	host.scale = 0.5;
	XCTAssertEqualWithAccuracy(HeightOf([host renderFrame:22]), whole, 0.02);
}

- (void)testTheProjectKeepsTheSteps
{
	OfxPortsHost *host = [self host];
	const double height = HeightOf([host renderFrame:30]);
	XCTAssertTrue([host.effect parameterClicked:4]);
	NSData *saved = [NSKeyedArchiver archivedDataWithRootObject:[host valueOf:kFxParameterId_PhysicsBake] requiringSecureCoding:YES error:NULL];
	XCTAssertGreaterThan(saved.length, 60 * 64);

	OfxPortsHost *again = [OfxPortsHost hostWithEffect:NSClassFromString(@"BouncePort")];
	again.hasSpace = YES;
	again.frame = host.frame;
	again.duration = host.duration;
	again.source = host.source;
	[again setValue:[NSKeyedUnarchiver unarchivedObjectOfClass:FxGripFrameData.class fromData:saved error:NULL] of:kFxParameterId_PhysicsBake];
	[again.effect pluginInstanceAddedToDocument];
	XCTAssertEqualWithAccuracy(HeightOf([again renderFrame:30]), height, 1e-6);
	XCTAssertEqual(((FxGripSceneKitPhysicsBackend *)((FxGripSceneKitEffect *)again.effect).spaceBackend).totalSimulationSteps, 0);
}

@end
