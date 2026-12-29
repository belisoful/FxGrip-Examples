// HistoGrid: the frame becomes ten by ten cells, each in the average color of its part.
//
// Every pixel needs the whole image, so the effect asks for all of it and works on the CPU.
//
// The button measures the frame at the time marker for the control in the inspector. FxPlug hands a frame to a
// render or to an analysis alone, so the click starts an analysis of that one frame.
#import <FxGrip/FxGrip.h>

enum : FxParameterId {
	kPreview = 1,
	kMeasure,
};
enum { kAcross = 10, kDown = 10 };
static NSString *const kCells = @"cells";
static const CGFloat kSide = 203;

#pragma mark - The parameter

// Holds the red, green, and blue of each cell, row by row from the upper left.
@interface HistoGridParameter : FxGripCustomParameter
@end

@interface HistoGridView : NSView <FxGripCustomViewDataDelegate>
@property (copy) NSArray<NSNumber *> *cells;
@end

@implementation HistoGridParameter

+ (NSString *)parameterTypeString { return @"histogrid"; }
+ (FxParameterType)parameterType { return 1002; }

+ (NSSet<Class> *)customValueClasses
{
	return [FxGripDictionary.classesForParameter.set setByAddingObject:FxGripDictionary.class];
}

+ (NSObject<NSSecureCoding, NSCopying> *)defaultCustomValueForParameter:(NSDictionary *)parameter
{
	return [FxGripDictionary dictionaryWithDictionary:@{}];
}

- (NSView *)newParameterView
{
	return [[HistoGridView alloc] initWithFrame:NSMakeRect(0, 0, kSide, kSide)];
}

@end

@implementation HistoGridView

- (BOOL)isFlipped { return YES; }

- (void)updateFromCustomData:(NSObject<NSSecureCoding, NSCopying> *)value
{
	if ([value isKindOfClass:FxGripDictionary.class]) {
		self.cells = ((FxGripDictionary *)value).data[kCells];
		self.needsDisplay = YES;
	}
}

// Black until the first click.
- (void)drawRect:(NSRect)dirtyRect
{
	[NSColor.blackColor setFill];
	NSRectFill(self.bounds);
	const CGFloat side = kSide / (int)kAcross;
	for (NSUInteger i = 0; i < self.cells.count / 3; i++) {
		[[NSColor colorWithSRGBRed:self.cells[i * 3].doubleValue green:self.cells[i * 3 + 1].doubleValue blue:self.cells[i * 3 + 2].doubleValue alpha:1] setFill];
		NSRectFill(NSMakeRect(i % kAcross * side, i / kAcross * side, side, side));
	}
}

@end

#pragma mark - The effect

@interface HistoGridPort : FxGripTileableEffect <FxGripRegisteredPlugin, FxGripTileableEffectCoderState, FxAnalyzer>
@end

@implementation HistoGridPort
{
	CMTimeRange _asked;                // The frame the click asks for.
	NSArray<NSNumber *> *_measured;    // Its cells.
}

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"HistoGrid",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Shows the average colors of ten by ten cells",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"FD20AA9F-E138-4C31-AF32-5A32EB30A5AD",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = NO;
		self.desiredProcessingColorInfo = kFxImageColorInfo_RGB_GAMMA_VIDEO;
		[self registerParameterType:HistoGridParameter.class];
	}
	return self;
}

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
	NSMutableArray<NSDictionary *> *configuration = [super parametersConfiguration];
	[configuration addObjectsFromArray:@[
		@{@"id" : @(kPreview), @"type" : HistoGridParameter.parameterTypeString, @"name" : @"Preview", @"flags" : @[ @"customui", @"fullviewwidth", @"notanimatable" ]},
		@{@"id" : @(kMeasure), @"type" : @"button", @"name" : @"Measure This Frame", @"selector" : @"clickMeasure"},
	]];
	return configuration;
}

- (BOOL)pluginCoder:(NSCoder *)coder atTime:(CMTime)renderTime quality:(FxQuality)quality error:(NSError **)error
{
	return YES;
}

- (BOOL)sourceTileRect:(FxRect *)sourceTileRect
	  sourceImageIndex:(NSUInteger)sourceImageIndex
		  sourceImages:(NSArray<FxImageTile *> *)sourceImages
   destinationTileRect:(FxRect)destinationTileRect
	  destinationImage:(FxImageTile *)destinationImage
		   pluginCoder:(NSCoder *)coder
				atTime:(CMTime)renderTime
				 error:(NSError **)error
{
	*sourceTileRect = sourceImages[sourceImageIndex].imagePixelBounds;
	return YES;
}

// The average color of each cell, row by row from the upper left.
static void Measure(FxGripTilePixels *source, FxRect image, simd_float3 cells[])
{
	const int width = FxGripRectWidth(image);
	const int height = FxGripRectHeight(image);
	dispatch_apply(kDown, DISPATCH_APPLY_AUTO, ^(size_t row) {
		for (int column = 0; column < kAcross; column++) {
			simd_double3 sum = 0;
			int count = 0;
			for (int y = (int)row * height / kDown; y < ((int)row + 1) * height / kDown; y++) {
				for (int x = column * width / kAcross; x < (column + 1) * width / kAcross; x++) {
					const simd_float4 color = [source pixelAtX:image.left + x y:image.top - 1 - y];
					if (color.w > 0) {
						sum += simd_double(color.xyz / color.w);
					}
					count++;
				}
			}
			cells[row * kAcross + column] = simd_float(sum / MAX(count, 1));
		}
	});
}

#pragma mark - The button

- (void)clickMeasure
{
	CMTime now = self.apiManager.customParameterActionAPIv4.currentTime;
	[self inputTime:&now fromTimelineTime:now];
	_asked = CMTimeRangeMake(now, self.frameDuration);
	_measured = nil;
	NSError *error = nil;
	const BOOL started = [self startForwardAnalysisAtLocation:kFxAnalysisLocation_CPU error:&error];
	if (!started) {
		NSLog(@"HistoGrid: the host does not analyze the frame: %@", error);
	}
}

- (BOOL)desiredAnalysisTimeRange:(CMTimeRange *)desiredRange forInputWithTimeRange:(CMTimeRange)inputTimeRange error:(NSError **)error
{
	// Past the ends of the clip, the frame at that end.
	const CMTime last = CMTimeSubtract(CMTimeRangeGetEnd(inputTimeRange), _asked.duration);
	const CMTime start = CMTimeMaximum(CMTimeMinimum(_asked.start, last), inputTimeRange.start);
	*desiredRange = CMTimeRangeMake(start, _asked.duration);
	return YES;
}

- (id<NSSecureCoding, NSCopying>)analyzeImageTile:(FxImageTile *)frame atTime:(CMTime)frameTime frameIndex:(NSInteger)frameIndex error:(NSError **)error
{
	FxGripTilePixels *pixels = _measured == nil ? [FxGripTilePixels pixelsOfTile:frame error:error] : nil;
	if (pixels != nil) {
		simd_float3 cells[kAcross * kDown];
		Measure(pixels, frame.imagePixelBounds, cells);
		NSMutableArray<NSNumber *> *numbers = [NSMutableArray array];
		for (int i = 0; i < kAcross * kDown; i++) {
			[numbers addObjectsFromArray:@[ @(cells[i].x), @(cells[i].y), @(cells[i].z) ]];
		}
		_measured = numbers;
	}
	// The parameter keeps the cells, so FxGrip has no record to store.
	return nil;
}

- (BOOL)cleanupAnalysis:(NSError **)error
{
	if (_measured != nil) {
		HistoGridParameter *preview = (HistoGridParameter *)self[kPreview];
		[preview setValue:[FxGripDictionary dictionaryWithDictionary:@{kCells : _measured}] atTime:kCMTimeZero];
	}
	return [super cleanupAnalysis:error];
}

#pragma mark - The picture

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
				  sourceImages:(NSArray<FxImageTile *> *)sourceImages
				   pluginCoder:(NSCoder *)coder
						atTime:(CMTime)renderTime
						 error:(NSError **)error
{
	FxGripTilePixels *source = [FxGripTilePixels pixelsOfTile:sourceImages[0] error:error];
	FxGripTilePixels *output = [FxGripTilePixels pixelsForTile:destinationImage error:error];
	if (source == nil || output == nil) {
		return NO;
	}
	const FxRect image = sourceImages[0].imagePixelBounds;
	const int width = FxGripRectWidth(image);
	const int height = FxGripRectHeight(image);
	simd_float3 measured[kAcross * kDown];
	Measure(source, image, measured);

	const simd_float3 *cells = measured;
	[output forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger count) {
		const int fromTop = image.top - 1 - (int)y;
		const int down = MIN(MAX(((fromTop + 1) * kDown - 1) / height, 0), kDown - 1);
		for (NSUInteger i = 0; i < count; i++) {
			const int fromLeft = (int)(left + (NSInteger)i) - image.left;
			const int across = MIN(MAX(((fromLeft + 1) * kAcross - 1) / width, 0), kAcross - 1);
			const float alpha = [source pixelAtX:left + (NSInteger)i y:y].w;
			row[i] = simd_make_float4(cells[down * kAcross + across] * alpha, alpha);
		}
	}];
	return [output writeToTile:destinationImage error:error];
}

@end
