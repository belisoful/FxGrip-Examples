#import "OfxPortsHost.h"

// PortsHost.m keeps these to itself.
@interface PortsHost (OfxPrivate)
@property id<MTLDevice> device;
- (void)setRequests:(NSArray<FxImageTileRequest *> *)requests;
- (void)setSourceTile:(FxRect)tile;
- (BOOL)isGenerator;
- (FxRect)scaled:(FxRect)rect;
- (FxImageTile *)tileWithImage:(FxRect)image tile:(FxRect)bounds;
- (BOOL)setFloatValue:(double)value toParameter:(UInt32)parameterID atTime:(CMTime)time;
- (BOOL)setXValue:(double)x YValue:(double)y toParameter:(UInt32)parameterID atTime:(CMTime)time;
- (BOOL)addPopupMenuWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(UInt32)defaultValue menuEntries:(NSArray *)entries parameterFlags:(FxParameterFlags)flags;
@end

static NSMutableDictionary<NSString *, NSDictionary *> *OfxRecords(void)
{
	static NSMutableDictionary *records;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		records = [NSMutableDictionary dictionary];
	});
	return records;
}

PortsPixels OfxFlat(float red, float green, float blue, float alpha)
{
	return ^simd_float4(NSInteger x, NSInteger y) {
		return simd_make_float4(red, green, blue, alpha);
	};
}

static FxRect Overlap(FxRect a, FxRect b)
{
	return (FxRect){.left = MAX(a.left, b.left), .bottom = MAX(a.bottom, b.bottom), .right = MIN(a.right, b.right), .top = MIN(a.top, b.top)};
}

static NSString *nextPluginUUID;

@implementation OfxPortsHost
{
	NSMutableDictionary<NSNumber *, NSMutableDictionary<NSValue *, id> *> *_keys;
	NSMutableDictionary<NSNumber *, NSArray<NSString *> *> *_menus;
}

+ (instancetype)hostWithEffect:(Class)effectClass
{
	NSDictionary *record = [effectClass registeredPlugInInformation:(id)NSNull.null];
	if (record != nil) {
		// Effects of other tests may still be alive and look for theirs.
		OfxRecords()[NSStringFromClass(effectClass)] = record;
		FxGripPluginInfo.testRegistrations = OfxRecords().allValues;
	}
	nextPluginUUID = record[@"uuid"];
	return [super hostWithEffect:effectClass];
}

// The effect asks its host for this in its initializer, before anyone can tell the host.
- (instancetype)init
{
	self = [super init];
	if (self != nil) {
		_pluginUUID = [nextPluginUUID copy];
		_zoom = 1;
	}
	return self;
}

- (PortsPixels)pictureForRequest:(FxImageTileRequest *)request
{
	PortsPixels picture = self.sourceForRequest != nil ? self.sourceForRequest(request) : nil;
	if (request.source == kFxImageTileRequestSourceParameter) {
		return picture;
	}
	if (CMTimeCompare(request.requestTime, kCMTimeZero) < 0 || CMTimeCompare(request.requestTime, self.duration) >= 0) {
		return nil;
	}
	return picture ?: self.source;
}

- (FxImageTile *)tileForRequest:(FxImageTileRequest *)request image:(FxRect)image part:(FxRect)part empty:(BOOL)empty
{
	const FxRect none = {0};
	part = Overlap(image, part);
	const BOOL noPixels = empty || part.left >= part.right || part.bottom >= part.top;
	FxImageTile *tile = noPixels ? [FxImageTile stubTileWithPixelBounds:none] : [self tileWithImage:image tile:part];
	tile.imagePixelBounds = empty ? none : image;
	tile.deviceRegistryID = self.device.registryID;
	tile.imageSource = request.source;
	tile.parameterID = request.parameterID;
	tile.mediaTime = request.requestTime;
	// As Final Cut Pro and Motion store the picture of an image well.
	tile.imageOrigin = request.source == kFxImageTileRequestSourceParameter ? kFxImageOrigin_TOP_LEFT : kFxImageOrigin_BOTTOM_LEFT;
	return tile;
}

- (BOOL)paint:(PortsPixels)picture on:(FxImageTile *)tile error:(NSError **)error
{
	if (tile.ioSurface == nil) {
		return YES;
	}
	FxGripTilePixels *pixels = [FxGripTilePixels pixelsForTile:tile error:error];
	const double scale = self.scale;
	[pixels forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger width) {
		for (NSUInteger x = 0; x < width; x++) {
			row[x] = picture((NSInteger)((left + (NSInteger)x) / scale), (NSInteger)(y / scale));
		}
	}];
	return [pixels writeToTile:tile error:error];
}

- (FxGripTilePixels *)renderWithState:(NSData *)state atTime:(CMTime)time tile:(FxRect)part error:(NSError **)error
{
	const BOOL generator = self.isGenerator;
	NSArray<FxImageTileRequest *> *requests = nil;
	if ([self.effect respondsToSelector:@selector(scheduleInputs:withPluginState:atTime:error:)]
		&& ![self.effect scheduleInputs:&requests withPluginState:state atTime:time error:error]) {
		return nil;
	}
	if (requests == nil && !generator) {
		requests = @[[[FxImageTileRequest alloc] initWithSource:kFxImageTileRequestSourceEffectClip time:time includeFilters:YES parameterID:0]];
	}
	requests = requests ?: @[];
	self.requests = requests;

	const FxRect image = [self scaled:self.frame];
	NSMutableArray<FxImageTile *> *sources = [NSMutableArray array];
	for (FxImageTileRequest *request in requests) {
		[sources addObject:[self tileForRequest:request image:image part:image empty:[self pictureForRequest:request] == nil]];
	}
	FxRect output = image;
	FxImageTile *destination = [self tileWithImage:image tile:image];
	if (![self.effect destinationImageRect:&output sourceImages:sources destinationImage:destination pluginState:state atTime:time error:error]) {
		return nil;
	}
	const FxRect tile = Overlap(output, part);
	destination = [self tileWithImage:output tile:tile];
	NSMutableArray<FxImageTile *> *parts = [NSMutableArray array];
	for (NSUInteger i = 0; i < sources.count; i++) {
		PortsPixels picture = [self pictureForRequest:requests[i]];
		FxRect needed = kFxRect_Empty;
		if (![self.effect sourceTileRect:&needed sourceImageIndex:i sourceImages:sources destinationTileRect:tile destinationImage:destination pluginState:state atTime:time error:error]) {
			return nil;
		}
		if (i == 0) {
			self.sourceTile = needed;
		}
		FxImageTile *source = [self tileForRequest:requests[i] image:image part:needed empty:picture == nil];
		if (![self paint:picture on:source error:error]) {
			return nil;
		}
		[parts addObject:source];
	}
	if (![self.effect renderDestinationImage:destination sourceImages:parts pluginState:state atTime:time error:error]) {
		return nil;
	}
	return [FxGripTilePixels pixelsOfTile:destination error:error];
}

#pragma mark - On-screen controls

- (id)apiForProtocol:(Protocol *)protocol
{
	if ([NSStringFromProtocol(protocol) hasPrefix:@"FxOnScreenControlAPI"]) {
		return self;
	}
	if (self.hasSpace && [NSStringFromProtocol(protocol) isEqualToString:@"Fx3DAPI_v5"]) {
		return self;
	}
	if ([NSStringFromProtocol(protocol) isEqualToString:@"FxKeyframeAPI_v3"] || [NSStringFromProtocol(protocol) hasPrefix:@"FxAnalysisAPI"]) {
		return self;
	}
	if (self.projectVersion != 0 && [NSStringFromProtocol(protocol) isEqualToString:@"FxVersioningAPI"]) {
		return self;
	}
	return [super apiForProtocol:protocol];
}

- (unsigned int)versionAtCreation
{
	return self.projectVersion;
}

- (BOOL)updateVersionAtCreation:(unsigned int)version
{
	self.projectVersion = version;
	return YES;
}

#pragma mark - Analysis

- (FxAnalysisState)analysisStateForEffect
{
	return kFxAnalysisState_NotAnalyzing;
}

- (BOOL)startForwardAnalysis:(FxAnalysisLocation)location error:(NSError **)error
{
	id<FxAnalyzer> analyzer = (id<FxAnalyzer>)self.effect;
	const CMTime frame = CMTimeMake(1, 30);
	CMTimeRange range = CMTimeRangeMake(kCMTimeZero, self.duration);
	if (![analyzer desiredAnalysisTimeRange:&range forInputWithTimeRange:range error:error] || ![analyzer setupAnalysisForTimeRange:range frameDuration:frame error:error]) {
		return NO;
	}
	for (CMTime time = range.start; CMTimeCompare(time, CMTimeRangeGetEnd(range)) < 0; time = CMTimeAdd(time, frame)) {
		FxImageTileRequest *request = [[FxImageTileRequest alloc] initWithSource:kFxImageTileRequestSourceEffectClip time:time includeFilters:YES parameterID:0];
		const FxRect image = [self scaled:self.frame];
		FxImageTile *tile = [self tileForRequest:request image:image part:image empty:NO];
		// Motion counts the rows of an analysis frame downward, and still names a bottom-left origin.
		tile.pixelTransform = [FxMatrix44 stubMatrixWithScaleX:self.scale scaleY:-self.scale translationX:0 translationY:image.bottom + image.top];
		tile.inversePixelTransform = [FxMatrix44 stubMatrixWithScaleX:1 / self.scale scaleY:-1 / self.scale translationX:0 translationY:(image.bottom + image.top) / self.scale];
		if (![self paint:[self pictureForRequest:request] on:tile error:error] || ![analyzer analyzeFrame:tile atTime:time error:error]) {
			return NO;
		}
	}
	return [analyzer cleanupAnalysis:error];
}

#pragma mark - Menus

- (NSArray<NSString *> *)menuOf:(UInt32)parameterID
{
	return _menus[@(parameterID)];
}

- (BOOL)addPopupMenuWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(UInt32)defaultValue menuEntries:(NSArray *)entries parameterFlags:(FxParameterFlags)flags
{
	_menus = _menus ?: [NSMutableDictionary dictionary];
	_menus[@(parameterID)] = entries;
	return [super addPopupMenuWithName:name parameterID:parameterID defaultValue:defaultValue menuEntries:entries parameterFlags:flags];
}

#pragma mark - Keyframes

- (NSArray<NSValue *> *)keyTimesOf:(UInt32)parameterID
{
	return [_keys[@(parameterID)].allKeys sortedArrayUsingComparator:^NSComparisonResult(NSValue *a, NSValue *b) {
		return CMTimeCompare(a.CMTimeValue, b.CMTimeValue);
	}] ?: @[];
}

- (id)keyedValueOf:(UInt32)parameterID atTime:(CMTime)time
{
	NSArray<NSValue *> *times = [self keyTimesOf:parameterID];
	NSDictionary<NSValue *, id> *values = _keys[@(parameterID)];
	NSValue *before = nil;
	for (NSValue *key in times) {
		if (CMTimeCompare(key.CMTimeValue, time) >= 0) {
			if (before == nil) {
				return values[key];
			}
			const double span = CMTimeGetSeconds(CMTimeSubtract(key.CMTimeValue, before.CMTimeValue));
			const double part = CMTimeGetSeconds(CMTimeSubtract(time, before.CMTimeValue)) / span;
			id a = values[before], b = values[key];
			if (![a isKindOfClass:NSArray.class]) {
				return @([a doubleValue] * (1 - part) + [b doubleValue] * part);
			}
			NSMutableArray *blend = [NSMutableArray array];
			for (NSUInteger i = 0; i < [a count]; i++) {
				[blend addObject:@([a[i] doubleValue] * (1 - part) + [b[i] doubleValue] * part)];
			}
			return blend;
		}
		before = key;
	}
	return values[before];
}

- (NSError *)channelCount:(NSUInteger *)count forParameter:(NSUInteger)parameterID
{
	*count = 1;
	return nil;
}

- (NSError *)keyframeCount:(NSUInteger *)count forParameter:(NSUInteger)parameterID andChannel:(NSUInteger)channel
{
	*count = _keys[@(parameterID)].count;
	return nil;
}

- (NSError *)addKeyframe:(const FxKeyframe *)keyframe toParameter:(NSUInteger)parameterID andChannel:(NSUInteger)channel
{
	const UInt32 number = (UInt32)parameterID;
	if (_keys[@(number)] == nil) {
		[self startKeysOf:number];
	}
	_keys[@(number)][[NSValue valueWithCMTime:keyframe->time]] = [self keyedValueOf:number atTime:keyframe->time] ?: [super valueOf:number];
	return nil;
}

- (NSError *)parameter:(NSUInteger)parameterID channel:(NSUInteger)channel hasKeyframe:(BOOL *)hasKeyframe atTime:(CMTime)time
{
	*hasKeyframe = _keys[@(parameterID)][[NSValue valueWithCMTime:time]] != nil;
	return nil;
}

- (void)startKeysOf:(UInt32)parameterID
{
	_keys = _keys ?: [NSMutableDictionary dictionary];
	_keys[@(parameterID)] = [NSMutableDictionary dictionary];
	__weak OfxPortsHost *weakSelf = self;
	[self animate:parameterID with:^id(CMTime time) {
		return [weakSelf keyedValueOf:parameterID atTime:time];
	}];
}

- (BOOL)setXValue:(double)x YValue:(double)y toParameter:(UInt32)parameterID atTime:(CMTime)time
{
	if (_keys[@(parameterID)] != nil) {
		_keys[@(parameterID)][[NSValue valueWithCMTime:time]] = @[ @(x), @(y) ];
		return YES;
	}
	return [super setXValue:x YValue:y toParameter:parameterID atTime:time];
}

- (NSError *)removeAllKeyframesForParameter:(NSUInteger)parameterID andChannel:(NSUInteger)channel
{
	[_keys removeObjectForKey:@(parameterID)];
	id (^none)(CMTime) = nil;
	[self animate:(UInt32)parameterID with:none];
	return nil;
}

- (BOOL)setFloatValue:(double)value toParameter:(UInt32)parameterID atTime:(CMTime)time
{
	if (_keys[@(parameterID)] != nil) {
		_keys[@(parameterID)][[NSValue valueWithCMTime:time]] = @(value);
		return YES;
	}
	return [super setFloatValue:value toParameter:parameterID atTime:time];
}

#pragma mark - Histograms

// A value is a dictionary from a channel's number to its five levels: black in, black out, white in, white
// out, gamma.
- (BOOL)getHistogramBlackIn:(double *)blackIn BlackOut:(double *)blackOut WhiteIn:(double *)whiteIn WhiteOut:(double *)whiteOut Gamma:(double *)gamma forChannel:(FxHistogramChannel)channel fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	NSArray<NSNumber *> *levels = [[self valueOf:parameterID] isKindOfClass:NSDictionary.class] ? [self valueOf:parameterID][@(channel)] : nil;
	levels = levels ?: @[ @0, @0, @1, @1, @1 ];
	*blackIn = levels[0].doubleValue;
	*blackOut = levels[1].doubleValue;
	*whiteIn = levels[2].doubleValue;
	*whiteOut = levels[3].doubleValue;
	*gamma = levels[4].doubleValue;
	return YES;
}

#pragma mark - The 3D scene

- (double)cameraDistance
{
	return 1.5 * self.inputBounds.size.height;
}

- (double)focalLengthAtTime:(CMTime)time error:(NSError **)error
{
	return 35;
}

- (FxMatrix44 *)layerMatrixAtTime:(CMTime)time error:(NSError **)error
{
	const CGSize size = self.inputBounds.size;
	Matrix44Data matrix = {{1, 0, 0, -size.width / 2}, {0, 1, 0, -size.height / 2}, {0, 0, 1, 0}, {0, 0, 0, 1}};
	return [[FxMatrix44 alloc] initWithMatrix44Data:matrix];
}

- (FxMatrix44 *)viewMatrixAtTime:(CMTime)time error:(NSError **)error
{
	Matrix44Data matrix = {{1, 0, 0, 0}, {0, 1, 0, 0}, {0, 0, 1, -self.cameraDistance}, {0, 0, 0, 1}};
	return [[FxMatrix44 alloc] initWithMatrix44Data:matrix];
}

- (FxMatrix44 *)metalProjectionMatrixAtTime:(CMTime)time error:(NSError **)error
{
	const CGSize size = self.inputBounds.size;
	const double distance = self.cameraDistance, near = distance / 100, far = distance * 100;
	Matrix44Data matrix = {{2 * distance / size.width, 0, 0, 0}, {0, 2 * distance / size.height, 0, 0}, {0, 0, far / (near - far), near * far / (near - far)}, {0, 0, -1, 0}};
	return [[FxMatrix44 alloc] initWithMatrix44Data:matrix];
}

- (BOOL)frustumLeft:(double *)left right:(double *)right bottom:(double *)bottom top:(double *)top near:(double *)near far:(double *)far atTime:(CMTime)time error:(NSError **)error
{
	const CGSize size = self.inputBounds.size;
	const double distance = self.cameraDistance;
	*near = distance / 100;
	*far = distance * 100;
	*right = size.width / 2 / 100;
	*left = -*right;
	*top = size.height / 2 / 100;
	*bottom = -*top;
	return YES;
}

#pragma mark - The canvas

- (CGRect)inputBounds
{
	const FxRect frame = self.frame;
	return CGRectMake(0, 0, frame.right - frame.left, frame.top - frame.bottom);
}

- (CGRect)objectBounds { return self.inputBounds; }
- (double)canvasZoom { return self.zoom; }
- (double)canvasPixelAspectRatio { return 1; }
- (double)pixelAspectRatio { return 1; }
- (double)backingScaleFactor { return 1; }
- (void)setCursor:(NSCursor *)cursor { }

- (void)convertPointFromSpace:(FxDrawingCoordinates)fromSpace fromX:(double)fromX fromY:(double)fromY toSpace:(FxDrawingCoordinates)toSpace toX:(double *)toX toY:(double *)toY
{
	const CGSize size = self.inputBounds.size;
	const CGSize object = CGSizeMake(size.width * self.zoom, size.height * self.zoom);
	const double x = fromSpace == kFxDrawingCoordinates_OBJECT ? fromX * object.width : fromX;
	const double y = fromSpace == kFxDrawingCoordinates_OBJECT ? fromY * object.height : fromY;
	*toX = toSpace == kFxDrawingCoordinates_OBJECT ? x / object.width : x;
	*toY = toSpace == kFxDrawingCoordinates_OBJECT ? y / object.height : y;
}

- (FxGripTilePixels *)drawControl:(FxGripOnScreenControl *)control atTime:(CMTime)time
{
	const CGSize size = self.inputBounds.size;
	const FxRect canvas = {.right = (SInt32)(size.width * self.zoom), .top = (SInt32)(size.height * self.zoom)};
	FxImageTile *tile = [FxImageTile stubTileWithPixelBounds:canvas pixelFormat:kCVPixelFormatType_128RGBAFloat device:self.device];
	[control drawOSCWithWidth:canvas.right height:canvas.top activePart:0 destinationImage:tile atTime:time];
	// The control does not wait for the GPU.
	for (int attempt = 0; attempt < 250; attempt++) {
		FxGripTilePixels *pixels = [FxGripTilePixels pixelsOfTile:tile error:NULL];
		for (NSUInteger i = 0; i < pixels.width * pixels.height; i++) {
			if (pixels.pixels[i].w > 0) {
				[NSThread sleepForTimeInterval:0.05];
				return [FxGripTilePixels pixelsOfTile:tile error:NULL];
			}
		}
		[NSThread sleepForTimeInterval:0.02];
	}
	return nil;
}

- (void)drag:(FxGripOnScreenControl *)control from:(CGPoint)from to:(CGPoint)to
{
	NSInteger part = 0;
	BOOL update = NO;
	[control hitTestOSCAtMousePositionX:from.x mousePositionY:from.y activePart:&part atTime:kCMTimeZero];
	XCTAssertNotEqual(part, 0, @"Nothing is at (%g, %g)", from.x, from.y);
	[control mouseDownAtPositionX:from.x positionY:from.y activePart:part modifiers:0 forceUpdate:&update atTime:kCMTimeZero];
	[control mouseDraggedAtPositionX:to.x positionY:to.y activePart:part modifiers:0 forceUpdate:&update atTime:kCMTimeZero];
	[control mouseUpAtPositionX:to.x positionY:to.y activePart:part modifiers:0 forceUpdate:&update atTime:kCMTimeZero];
}

@end
