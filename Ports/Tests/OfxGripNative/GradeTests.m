#import "OfxPortsHost.h"

@interface GradeTests : XCTestCase
@end

@implementation GradeTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"GradePort")];
	host.source = OfxFlat(0.5f, 0.25f, 0.75f, 1);
	return host;
}

- (void)expect:(OfxPortsHost *)host red:(double)red green:(double)green blue:(double)blue alpha:(double)alpha
{
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], red, green, blue, alpha, 2e-3);
}

- (void)choose:(NSString *)name in:(OfxPortsHost *)host
{
	FxGripPreset *preset = nil;
	for (FxGripPreset *candidate in [host.effect.apiManager.presetsAPIv1 pluginPresetsForTag:@"look"]) {
		preset = [candidate.name isEqualToString:name] ? candidate : preset;
	}
	XCTAssertNotNil(preset, @"%@", name);
	XCTAssertNil([host.effect.apiManager.presetsAPIv1 setPreset:preset options:kFxParameterPreset_Default atTime:kCMTimeZero]);
}

- (void)testPresetsSetTheCurves
{
	OfxPortsHost *host = [self host];
	[self expect:host red:0.5 green:0.25 blue:0.75 alpha:1];
	[self choose:@"Faded" in:host];
	[self expect:host red:0.5 green:0.35 blue:0.65 alpha:1];
	// A preset replaces the one before it.
	[self choose:@"Warm" in:host];
	[self expect:host red:0.55 green:0.25 blue:0.6 alpha:1];
	[self choose:@"Contrast" in:host];
	[self expect:host red:0.5 green:0.15 blue:0.85 alpha:1];
}

- (void)testTheMenuListsThePresets
{
	OfxPortsHost *host = [self host];
	XCTAssertEqualObjects([host nameOf:1], @"Presets");
	NSArray<NSString *> *names = [[host.effect.apiManager.presetsAPIv1 pluginPresetsForTag:@"look"] valueForKey:@"name"];
	XCTAssertEqualObjects(names, (@[ @"Contrast", @"Faded", @"Warm" ]));
	for (NSNumber *parameterID in @[ @1, @2, @3 ]) {
		XCTAssertEqualObjects([host.effect.apiManager.paramTagsAPIv1 parameterTags:parameterID.unsignedIntValue], @[ @"look" ]);
	}
}

- (void)testThePresetsHavePictures
{
	OfxPortsHost *host = [self host];
	for (FxGripPreset *preset in [host.effect.apiManager.presetsAPIv1 pluginPresetsForTag:@"look"]) {
		NSImage *picture = [[NSImage alloc] initWithContentsOfURL:preset.thumbnailURL];
		XCTAssertTrue(picture.valid, @"%@", preset.name);
		XCTAssertEqualObjects(preset.thumbnailURL.lastPathComponent.stringByDeletingPathExtension, preset.name);
	}
}

- (void)testLevels
{
	OfxPortsHost *host = [self host];
	[host setValue:@{ @1 : @[ @0, @0, @0.5, @1, @1 ], @2 : @[ @0, @0, @1, @1, @2 ], @3 : @[ @0.5, @0, @1, @1, @1 ] } of:2];
	[self expect:host red:1 green:0.5 blue:0.5 alpha:1];
	// The RGB channel, the output levels, and the alpha channel count too.
	[host setValue:@{ @0 : @[ @0.25, @0.1, @0.75, @0.9, @2 ], @1 : @[ @0, @0, @1, @0.8, @1 ], @4 : @[ @0, @0, @1, @0.5, @1 ] } of:2];
	double (^shared)(double) = ^double(double x) {
		return 0.1 + 0.8 * sqrt(MIN(MAX((x - 0.25) / 0.5, 0), 1));
	};
	[self expect:host red:shared(0.4) green:shared(0.25) blue:shared(0.75) alpha:0.5];
}

- (void)testAHalfSizeTile
{
	OfxPortsHost *host = [self host];
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(x / 64.0f, y / 48.0f, 0.5f, 1);
	};
	host.scale = 0.5;
	[self choose:@"Faded" in:host];
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 8, .bottom = 4, .right = 24, .top = 20}];
	OfxAssertPixel([part pixelAtX:16 y:6], 0.2 + 0.6 * 0.5, 0.2 + 0.6 * 0.25, 0.5, 1, 2e-3);
}

- (void)testTheEditorHoldsTheCurves
{
	OfxPortsHost *host = [self host];
	[self choose:@"Faded" in:host];
	FxGripCurveSetEditorView *view = (FxGripCurveSetEditorView *)[host.effect createViewForParameterID:3];
	XCTAssertEqual(view.editors.count, 4);
	XCTAssertEqualWithAccuracy([[view.curveSet curveForKey:@"luma"] pointAtIndex:0].y, 0.2, 1e-9);
	NSData *data = [NSKeyedArchiver archivedDataWithRootObject:[host valueOf:3] requiringSecureCoding:YES error:NULL];
	XCTAssertNotNil([NSKeyedUnarchiver unarchivedObjectOfClasses:[host.effect classesForCustomParameterID:3] fromData:data error:NULL]);
}

- (void)testAPresetFromTheMenuLeavesACurveSet
{
	OfxPortsHost *host = [self host];
	NSArray<NSString *> *entries = [host menuOf:1];
	XCTAssertTrue([entries containsObject:@"Warm"]);
	[host changeValue:@([entries indexOfObject:@"Warm"]) of:1];
	[self expect:host red:0.55 green:0.25 blue:0.6 alpha:1];
	XCTAssertTrue([[host valueOf:3] isKindOfClass:FxGripCurveSetData.class]);
}

@end
