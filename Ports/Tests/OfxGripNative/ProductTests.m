#import "OfxPortsHost.h"

static NSString *const kFirstUse = @"FxGripTrialFirstUse-D9F7CA27-1027-4836-971E-AFF73F906E73";
static NSString *const kLastSeen = @"FxGripTrialLastSeen-D9F7CA27-1027-4836-971E-AFF73F906E73";

@interface ProductTests : XCTestCase
@end

@implementation ProductTests

- (void)setUp
{
	[NSUserDefaults.standardUserDefaults removeObjectForKey:kFirstUse];
	[NSUserDefaults.standardUserDefaults removeObjectForKey:kLastSeen];
}

- (void)tearDown
{
	[NSUserDefaults.standardUserDefaults removeObjectForKey:kFirstUse];
	[NSUserDefaults.standardUserDefaults removeObjectForKey:kLastSeen];
}

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"ProductPort")];
	host.source = OfxFlat(0.4f, 0.1f, 0, 1);
	return host;
}

static double MostDifference(FxGripTilePixels *pixels, simd_float4 color)
{
	double most = 0;
	for (NSUInteger i = 0; i < pixels.width * pixels.height; i++) {
		most = MAX(most, simd_reduce_max(simd_abs(pixels.pixels[i] - color)));
	}
	return most;
}

- (void)testGainAndClip
{
	OfxPortsHost *host = [self host];
	[host setValue:@4 of:1];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 1.6, 0.4, 0, 1, 1e-5);
	[host setValue:@YES of:2];
	host.scale = 0.5;
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 1, 0.4, 0, 1, 1e-5);
}

- (void)testAProjectOfVersionOneKeepsItsLook
{
	OfxPortsHost *host = [self host];
	host.projectVersion = 1000;
	[host setValue:@4 of:3];
	[host.effect pluginInstanceAddedToDocument];
	XCTAssertEqual(host.projectVersion, 2000);
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 1, 0.4, 0, 1, 1e-5);
}

- (void)testAProjectOfVersionTwoStaysAsItIs
{
	OfxPortsHost *host = [self host];
	host.projectVersion = 2000;
	[host setValue:@4 of:3];
	[host.effect pluginInstanceAddedToDocument];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0.4, 0.1, 0, 1, 1e-5);
}

- (void)testAFrameHasAMarkAfterTheTrial
{
	OfxPortsHost *host = [self host];
	XCTAssertEqual(host.effect.licensing.licenseStatus, FxGripLicenseStatusTrial);
	host.source = OfxFlat(0.25f, 0.25f, 0.25f, 1);
	host.frame = (FxRect){.right = 640, .top = 360};
	XCTAssertLessThan(MostDifference([host renderFrame:0], simd_make_float4(0.25, 0.25, 0.25, 1)), 1e-5);

	[NSUserDefaults.standardUserDefaults setObject:[NSDate dateWithTimeIntervalSinceNow:-15.0 * 24 * 60 * 60] forKey:kFirstUse];
	OfxPortsHost *late = [self host];
	XCTAssertEqual(late.effect.licensing.licenseStatus, FxGripLicenseStatusExpired);
	late.source = host.source;
	late.frame = host.frame;
	XCTAssertGreaterThan(MostDifference([late renderFrame:0], simd_make_float4(0.25, 0.25, 0.25, 1)), 0.05);
}

- (void)testTheMenusAreThere
{
	OfxPortsHost *host = [self host];
	XCTAssertNotNil(host.effect.aboutMenu);
	XCTAssertNotNil(host.effect[kFxParameterId_AboutMenu]);
	XCTAssertTrue(host.effect[3].flagHidden);
#ifdef DEBUG
	XCTAssertNotNil(host.effect[kFxParameterId_DebugMenu]);
#else
	XCTAssertNil(host.effect[kFxParameterId_DebugMenu]);
#endif
}

@end
