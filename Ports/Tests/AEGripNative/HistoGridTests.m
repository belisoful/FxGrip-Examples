#import "NativeHost.h"

@interface HistoAnalysis : NSObject <FxAnalysisAPI_v2>
@property NSUInteger starts;
@end

@implementation HistoAnalysis

- (FxAnalysisState)analysisStateForEffect { return kFxAnalysisState_NotAnalyzing; }

- (BOOL)startForwardAnalysis:(FxAnalysisLocation)location error:(NSError **)error
{
	self.starts++;
	return location == kFxAnalysisLocation_CPU;
}

- (BOOL)startBackwardAnalysis:(FxAnalysisLocation)location error:(NSError **)error { return NO; }
- (BOOL)startForwardAnalysis:(FxAnalysisLocation)location ofParameter:(UInt32)parameterID error:(NSError **)error { return NO; }
- (BOOL)startBackwardAnalysis:(FxAnalysisLocation)location ofParameter:(UInt32)parameterID error:(NSError **)error { return NO; }

@end

@interface HistoGridTests : XCTestCase
@end

@implementation HistoGridTests

static simd_float4 HistoPicture(NSInteger x, NSInteger y)
{
	const float alpha = (x + y) % 5 == 0 ? 0 : (x + y) % 2 == 0 ? 0.5f : 1;
	return simd_make_float4(simd_make_float3(x / 64.0f, y / 48.0f, 0.25f) * alpha, alpha);
}

// The average of the straight colors, with rows counted from the top.
static simd_float3 Average(int column, int row, int width, int height, int step)
{
	simd_double3 sum = 0;
	int count = 0;
	for (int y = row * height / 10; y < (row + 1) * height / 10; y++) {
		for (int x = column * width / 10; x < (column + 1) * width / 10; x++, count++) {
			const simd_float4 color = HistoPicture(x * step, (height - 1 - y) * step);
			sum += color.w > 0 ? simd_double(color.xyz / color.w) : 0;
		}
	}
	return simd_float(sum / count);
}

- (void)testCellsHaveTheirAverageColor
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"HistoGridPort")];
	host.source = ^(NSInteger x, NSInteger y) { return HistoPicture(x, y); };
	FxGripTilePixels *pixels = [host renderFrame:0];
	// Column 1 is pixels 6 to 11, and row 9 from the top is the lowest 5 rows.
	NativeAssertPixel([pixels pixelAtX:6 y:1], simd_make_float4(Average(1, 9, 64, 48, 1), 1), 1e-5, @"cell");
	NativeAssertPixel([pixels pixelAtX:11 y:47], simd_make_float4(Average(1, 0, 64, 48, 1) * 0.5f, 0.5f), 1e-5, @"cell");
	NativeAssertPixel([pixels pixelAtX:63 y:47], simd_make_float4(0, 0, 0, 0), 0, @"clear");
}

- (void)testATileMeasuresTheWholeImage
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"HistoGridPort")];
	host.source = ^(NSInteger x, NSInteger y) { return HistoPicture(x, y); };
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:NativeRect(0, 0, 8, 8)];
	XCTAssertTrue(FxGripRectEqualToRect(host.sourceTile, NativeRect(0, 0, 32, 24)));
	// Pixel (4, 2) is in column 1 (3 to 5) and row 9 from the top. Its alpha is that of (8, 4).
	NativeAssertPixel([part pixelAtX:4 y:2], simd_make_float4(Average(1, 9, 32, 24, 2) * 0.5f, 0.5f), 1e-5, @"tile");
}

// A host that analyzes one frame of the picture, which grows brighter with time, as soon as it is asked.
- (void)testTheButtonMeasuresTheFrameAtTheTimeMarker
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"HistoGridPort")];
	XCTAssertEqualObjects([host nameOf:2], @"Measure This Frame");
	FxGripTileableEffect<FxAnalyzer> *effect = (id)host.effect;
	HistoAnalysis *analysis = [[HistoAnalysis alloc] init];
	[host setAPI:analysis forProtocol:@protocol(FxAnalysisAPI_v2)];
	NSView *view = [effect createViewForParameterID:1];
	XCTAssertTrue(NSEqualSizes(view.frame.size, NSMakeSize(203, 203)));

	for (NSNumber *frame in @[ @7, @900 ]) {
		const int number = frame.intValue;
		analysis.starts = 0;
		host.now = CMTimeMake(number, 30);
		[host click:2];
		XCTAssertEqual(analysis.starts, 1);

		NSError *error = nil;
		CMTimeRange range = kCMTimeRangeInvalid;
		XCTAssertTrue([effect desiredAnalysisTimeRange:&range forInputWithTimeRange:CMTimeRangeMake(kCMTimeZero, CMTimeMake(300, 30)) error:&error], @"%@", error);
		// The clip has 300 frames.
		const int shown = MIN(number, 299);
		XCTAssertEqual(CMTimeCompare(range.start, CMTimeMake(shown, 30)), 0);
		XCTAssertEqual(CMTimeCompare(range.duration, CMTimeMake(1, 30)), 0);

		FxImageTile *tile = [FxImageTile stubTileWithPixelBounds:NativeRect(0, 0, 64, 48) pixelFormat:kCVPixelFormatType_128RGBAFloat device:MTLCreateSystemDefaultDevice()];
		// Motion counts the rows of an analysis frame downward.
		tile.pixelTransform = [FxMatrix44 stubMatrixWithScaleX:1 scaleY:-1 translationX:32 translationY:24];
		FxGripTilePixels *pixels = [FxGripTilePixels pixelsForTile:tile error:&error];
		[pixels forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger width) {
			for (NSUInteger x = 0; x < width; x++) {
				row[x] = HistoPicture(left + (NSInteger)x, y) * simd_make_float4(1, 1, shown / 300.0f, 1);
			}
		}];
		XCTAssertTrue([pixels writeToTile:tile error:&error], @"%@", error);
		XCTAssertTrue([effect setupAnalysisForTimeRange:range frameDuration:range.duration error:&error], @"%@", error);
		XCTAssertTrue([effect analyzeFrame:tile atTime:range.start error:&error], @"%@", error);
		XCTAssertTrue([effect cleanupAnalysis:&error], @"%@", error);

		NSArray<NSNumber *> *cells = ((FxGripDictionary *)[host valueOf:1]).data[@"cells"];
		XCTAssertEqual(cells.count, 300);
		const simd_float3 expected = Average(1, 9, 64, 48, 1) * simd_make_float3(1, 1, shown / 300.0f);
		for (int channel = 0; channel < 3; channel++) {
			XCTAssertEqualWithAccuracy(cells[91 * 3 + channel].floatValue, expected[channel], 1e-5);
		}

		// The control shows the cells once the main queue has run.
		[self waitForMainQueue];
		NSBitmapImageRep *image = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
		[view cacheDisplayInRect:view.bounds toBitmapImageRep:image];
		const NSInteger pixel = image.pixelsWide / 203;
		NSColor *color = [[image colorAtX:30 * pixel y:195 * pixel] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
		XCTAssertEqualWithAccuracy(color.redComponent, expected.x, 0.02);
		XCTAssertEqualWithAccuracy(color.greenComponent, expected.y, 0.02);
		XCTAssertEqualWithAccuracy(color.blueComponent, expected.z, 0.02);
	}
}

- (void)waitForMainQueue
{
	XCTestExpectation *ran = [self expectationWithDescription:@"main queue"];
	dispatch_async(dispatch_get_main_queue(), ^{ [ran fulfill]; });
	[self waitForExpectations:@[ ran ] timeout:10];
}

@end
