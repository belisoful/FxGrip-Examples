#import "NativeHost.h"
#import <objc/message.h>

@interface PortsHost (NativeHost)
@property (strong) NSArray<FxImageTileRequest *> *requests;
@property FxRect sourceTile;
@property BOOL rendering;
- (id)apiForProtocol:(Protocol *)protocol;
- (BOOL)addPopupMenuWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(UInt32)defaultValue menuEntries:(NSArray *)entries parameterFlags:(FxParameterFlags)flags;
- (BOOL)setParameterFlags:(FxParameterFlags)flags toParameter:(UInt32)parameterID;
- (FxRect)scaled:(FxRect)rect;
- (FxImageTile *)tileWithImage:(FxRect)image tile:(FxRect)bounds;
@end

void NativeAssertPixel(simd_float4 pixel, simd_float4 expected, float accuracy, NSString *what)
{
	for (int i = 0; i < 4; i++) {
		XCTAssertEqualWithAccuracy(pixel[i], expected[i], accuracy, @"%@: channel %d of (%f %f %f %f)", what, i, pixel.x, pixel.y, pixel.z, pixel.w);
	}
}

FxRect NativeRect(int left, int bottom, int right, int top)
{
	return (FxRect){.left = left, .bottom = bottom, .right = right, .top = top};
}

static FxRect NativeCut(FxRect a, FxRect b)
{
	FxRect cut = NativeRect(MAX(a.left, b.left), MAX(a.bottom, b.bottom), MIN(a.right, b.right), MIN(a.top, b.top));
	return cut.left < cut.right && cut.bottom < cut.top ? cut : NativeRect(0, 0, 0, 0);
}

@implementation NativeHost
{
	NSMutableDictionary<NSNumber *, NSArray<NSString *> *> *_menus;
	NSArray<NSValue *> *_sourceTiles;
	FxRect _output;
}

@synthesize sourceTiles = _sourceTiles;
@synthesize output = _output;

- (instancetype)init
{
	self = [super init];
	if (self != nil) {
		_menus = [NSMutableDictionary dictionary];
		_now = kCMTimeZero;
	}
	return self;
}

- (id)apiForProtocol:(Protocol *)protocol
{
	if (self.rendering) {
		return nil;
	}
	if (protocol_isEqual(protocol, @protocol(FxDynamicParameterAPI_v3)) || protocol_isEqual(protocol, @protocol(FxCustomParameterActionAPI_v4))) {
		return self;
	}
	return [super apiForProtocol:protocol];
}

- (void)click:(UInt32)parameterID
{
	SEL selector = NSSelectorFromString([self valueOf:parameterID]);
	XCTAssertTrue([self.effect respondsToSelector:selector], @"The effect has no %@", NSStringFromSelector(selector));
	((void (*)(id, SEL))objc_msgSend)(self.effect, selector);
}

+ (instancetype)hostWithEffect:(Class)effectClass
{
	FxGripPluginInfo.testRegistrations = nil;
	return [super hostWithEffect:effectClass];
}

+ (instancetype)hostWithRegisteredEffect:(Class)effectClass
{
	return [self hostWithRegisteredEffect:effectClass saved:@{}];
}

+ (instancetype)hostWithRegisteredEffect:(Class)effectClass saved:(NSDictionary<NSNumber *, id> *)values
{
	FxGripPluginInfo.testRegistrations = @[ [(id)effectClass registeredPlugInInformation:(id _Nonnull)nil] ];
	NativeHost *host = [super hostWithEffect:effectClass];
	for (NSNumber *parameterID in values) {
		[host setValue:values[parameterID] of:parameterID.unsignedIntValue];
	}
	[host.effect pluginInstanceAddedToDocument];
	return host;
}

#pragma mark - FxCustomParameterActionAPI_v4

- (void)startAction:(id)sender {}
- (void)endAction:(id)sender {}
- (CMTime)currentTime { return self.now; }

#pragma mark - FxDynamicParameterAPI_v3

- (BOOL)addPopupMenuWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(UInt32)defaultValue menuEntries:(NSArray *)entries parameterFlags:(FxParameterFlags)flags
{
	_menus[@(parameterID)] = entries;
	return [super addPopupMenuWithName:name parameterID:parameterID defaultValue:defaultValue menuEntries:entries parameterFlags:flags];
}

- (NSArray<NSString *> *)menuOf:(UInt32)parameterID { return _menus[@(parameterID)]; }

- (UInt32)parameterCount { return (UInt32)self.parameterIDs.count; }
- (UInt32)parameterIDAtIndex:(UInt32)index { return self.parameterIDs[index].unsignedIntValue; }

- (NSError *)refusal
{
	return [NSError errorWithDomain:@"NativeHost" code:1 userInfo:@{NSLocalizedDescriptionKey : @"The test host does not keep this"}];
}

- (NSError *)removeParameter:(UInt32)parameterID { return [self refusal]; }

- (NSError *)parameter:(UInt32)parameterID name:(NSString **)parameterName
{
	*parameterName = [self nameOf:parameterID];
	return nil;
}

- (NSError *)setParameter:(UInt32)parameterID name:(NSString *)newName { return [self refusal]; }
- (NSError *)parameter:(UInt32)parameterID floatMinimum:(double *)min maximum:(double *)max sliderMinimum:(double *)sliderMin sliderMaximum:(double *)sliderMax { return [self refusal]; }
- (NSError *)setParameter:(UInt32)parameterID floatMinimum:(double)min maximum:(double)max sliderMinimum:(double)sliderMin sliderMaximum:(double)sliderMax { return [self refusal]; }
- (NSError *)parameter:(UInt32)parameterID intMinimum:(int *)min maximum:(int *)max sliderMinimum:(int *)sliderMin sliderMaximum:(int *)sliderMax { return [self refusal]; }
- (NSError *)setParameter:(UInt32)parameterID intMinimum:(int)min maximum:(int)max sliderMinimum:(int)sliderMin sliderMaximum:(int)sliderMax { return [self refusal]; }

- (NSError *)setPopupMenuParameter:(UInt32)parameterID entries:(NSArray *)newEntries defaultValue:(UInt32)defaultIndex
{
	_menus[@(parameterID)] = newEntries;
	return nil;
}

- (BOOL)setAsDefaultsAtTime:(CMTime)time withError:(NSError **)error { return YES; }

#pragma mark - Rendering

- (FxRect)boundsOf:(FxImageTileRequest *)request
{
	return [self scaled:self.boundsForRequest != nil ? self.boundsForRequest(request) : self.frame];
}

- (void)describe:(FxImageTile *)tile request:(FxImageTileRequest *)request
{
	tile.imageSource = request.source;
	tile.parameterID = request.parameterID;
	tile.mediaTime = request.requestTime;
}

- (FxGripTilePixels *)renderWithState:(NSData *)state atTime:(CMTime)time tile:(FxRect)part error:(NSError **)error
{
	const BOOL generator = [self.effect isKindOfClass:FxGripTileableGenerator.class];
	NSArray<FxImageTileRequest *> *requests = nil;
	if ([self.effect respondsToSelector:@selector(scheduleInputs:withPluginState:atTime:error:)]
		&& ![self.effect scheduleInputs:&requests withPluginState:state atTime:time error:error]) {
		return nil;
	}
	if (requests == nil && !generator) {
		requests = @[[[FxImageTileRequest alloc] initWithSource:kFxImageTileRequestSourceEffectClip time:time includeFilters:YES parameterID:0]];
	}
	self.requests = requests ?: @[];

	// Like a host, the size calls see images without pixels.
	NSMutableArray<FxImageTile *> *plans = [NSMutableArray array];
	for (FxImageTileRequest *request in self.requests) {
		const FxRect bounds = [self boundsOf:request];
		FxImageTile *plan = [FxImageTile stubTileWithPixelBounds:bounds];
		plan.pixelTransform = [FxMatrix44 stubMatrixWithScale:self.scale];
		plan.inversePixelTransform = [FxMatrix44 stubMatrixWithScale:1 / self.scale];
		[self describe:plan request:request];
		[plans addObject:plan];
	}
	const FxRect image = [self scaled:self.frame];
	_output = image;
	FxImageTile *destination = [self tileWithImage:image tile:image];
	if (![self.effect destinationImageRect:&_output sourceImages:plans destinationImage:destination pluginState:state atTime:time error:error]) {
		return nil;
	}
	const FxRect tile = NativeCut(_output, part);
	destination = [self tileWithImage:_output tile:tile];

	NSMutableArray<FxImageTile *> *sources = [NSMutableArray array];
	NSMutableArray<NSValue *> *needs = [NSMutableArray array];
	for (NSUInteger i = 0; i < plans.count; i++) {
		FxImageTileRequest *request = self.requests[i];
		FxRect needed = kFxRect_Empty;
		if (![self.effect sourceTileRect:&needed sourceImageIndex:i sourceImages:plans destinationTileRect:tile destinationImage:destination pluginState:state atTime:time error:error]) {
			return nil;
		}
		[needs addObject:[NSValue valueWithBytes:&needed objCType:@encode(FxRect)]];
		if (i == 0) {
			self.sourceTile = needed;
		}
		const FxRect whole = plans[i].imagePixelBounds;
		const FxRect cut = NativeCut(whole, needed);
		if (cut.left == cut.right) {
			FxImageTile *empty = [FxImageTile stubTileWithPixelBounds:whole];
			empty.tilePixelBounds = cut;
			empty.pixelTransform = plans[i].pixelTransform;
			empty.inversePixelTransform = plans[i].inversePixelTransform;
			[self describe:empty request:request];
			[sources addObject:empty];
			continue;
		}
		FxImageTile *source = [self tileWithImage:whole tile:cut];
		[self describe:source request:request];
		PortsPixels picture = (self.sourceForRequest != nil ? self.sourceForRequest(request) : nil) ?: self.source;
		FxGripTilePixels *pixels = [FxGripTilePixels pixelsForTile:source error:error];
		const double scale = self.scale;
		[pixels forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger width) {
			for (NSUInteger x = 0; x < width; x++) {
				row[x] = picture((NSInteger)floor((left + (NSInteger)x) / scale), (NSInteger)floor(y / scale));
			}
		}];
		if (![pixels writeToTile:source error:error]) {
			return nil;
		}
		[sources addObject:source];
	}
	_sourceTiles = needs;
	if (![self.effect renderDestinationImage:destination sourceImages:sources pluginState:state atTime:time error:error]) {
		return nil;
	}
	return [FxGripTilePixels pixelsOfTile:destination error:error];
}

@end

@implementation NativePath

+ (instancetype)pathWithVertices:(NSArray<NSValue *> *)vertices
{
	NativePath *path = [[self alloc] init];
	path.verticesAtTime = ^(CMTime time) { return vertices; };
	return path;
}

- (id)identifier { return self; }

- (NSUInteger)numberOfPathsAtTime:(CMTime)time { return 1; }

- (BOOL)pathID:(FxPathID *)pathID forIndex:(NSUInteger)index error:(NSError **)error
{
	*pathID = (__bridge FxPathID)self;
	return index == 0;
}

- (BOOL)name:(NSString **)name ofPath:(FxPathID)pathID error:(NSError **)error
{
	*name = @"Mask";
	return YES;
}

- (BOOL)isPath:(FxPathID)pathID open:(BOOL *)isOpen atTime:(CMTime)time error:(NSError **)error
{
	*isOpen = self.open;
	return YES;
}

- (BOOL)isPath:(FxPathID)pathID inverted:(BOOL *)isInverted atTime:(CMTime)time error:(NSError **)error
{
	*isInverted = NO;
	return YES;
}

- (BOOL)style:(FxPathStyle *)style ofPath:(FxPathID)pathID error:(NSError **)error
{
	*style = kFxPathStyle_Linear;
	return YES;
}

- (BOOL)length:(double *)length ofPath:(FxPathID)pathID atTime:(CMTime)time error:(NSError **)error { return NO; }
- (BOOL)length:(double *)length ofSegment:(NSUInteger)segment ofPath:(FxPathID)pathID atTime:(CMTime)time error:(NSError **)error { return NO; }

- (BOOL)numberOfVertices:(NSUInteger *)count inPath:(FxPathID)pathID atTime:(CMTime)time error:(NSError **)error
{
	*count = self.verticesAtTime(time).count;
	return YES;
}

- (BOOL)vertex:(FxVertex *)vertex atIndex:(NSUInteger)index ofPath:(FxPathID)pathID atTime:(CMTime)time error:(NSError **)error
{
	const NSPoint point = self.verticesAtTime(time)[index].pointValue;
	*vertex = (FxVertex){.location = {point.x, point.y}, .interpStyle = kFxPathStyle_Linear};
	return YES;
}

- (BOOL)point:(FxPoint2D *)point atPercentageOfDistance:(double)percent alongPath:(FxPathID)pathID atTime:(CMTime)time error:(NSError **)error { return NO; }
- (BOOL)point:(FxPoint2D *)point atPercentageOfParameter:(double)percent alongPath:(FxPathID)pathID atTime:(CMTime)time error:(NSError **)error { return NO; }
- (BOOL)blendMode:(FxPathBlendMode *)blendMode ofPath:(FxPathID)pathID error:(NSError **)error { return NO; }
- (BOOL)setPath:(FxPathID)pathID toColor:(FxPathColor)color error:(NSError **)error { return NO; }
- (BOOL)pathGeometryInfo:(FxPathGeometryInfo *)info forPath:(FxPathID)pathID atTime:(CMTime)time error:(NSError **)error { return NO; }

@end

@implementation NativeLight
{
	NSColor *_held;
}

- (NSUInteger)numberOfLightsAtTime:(CMTime)time { return self.count; }

- (BOOL)lightInfo:(FxLight *)light forLight:(NSUInteger)index atTime:(CMTime)time error:(NSError **)error
{
	_held = [NSColor colorWithSRGBRed:self.color.x green:self.color.y blue:self.color.z alpha:1];
	*light = (FxLight){.version = 3, .time = time, .lightType = kFxLightType_Point, .color = _held, .intensity = 1};
	return YES;
}

@end

@implementation NativeCanvas

- (void)convertPointFromSpace:(FxDrawingCoordinates)fromSpace fromX:(double)fromX fromY:(double)fromY toSpace:(FxDrawingCoordinates)toSpace toX:(double *)toX toY:(double *)toY
{
	const CGSize size = {self.image.width * self.zoom, self.image.height * self.zoom};
	CGPoint object = {fromX, fromY};
	if (fromSpace == kFxDrawingCoordinates_CANVAS) {
		object = CGPointMake((fromX - self.origin.x) / size.width, (fromY - self.origin.y) / size.height);
	}
	const BOOL canvas = toSpace == kFxDrawingCoordinates_CANVAS;
	*toX = canvas ? self.origin.x + object.x * size.width : object.x;
	*toY = canvas ? self.origin.y + object.y * size.height : object.y;
}

- (double)canvasZoom { return self.zoom; }
- (double)canvasPixelAspectRatio { return 1; }
- (CGRect)objectBounds { return (CGRect){CGPointZero, self.image}; }
- (CGRect)inputBounds { return (CGRect){CGPointZero, self.image}; }
- (double)pixelAspectRatio { return 1; }

- (void)objectWidth:(NSUInteger *)width height:(NSUInteger *)height pixelAspectRatio:(double *)aspect
{
	*width = self.image.width;
	*height = self.image.height;
	*aspect = 1;
}

- (void)inputWidth:(NSUInteger *)width height:(NSUInteger *)height pixelAspectRatio:(double *)aspect
{
	[self objectWidth:width height:height pixelAspectRatio:aspect];
}

- (FxMatrix44 *)objectToScreenTransform { return [[FxMatrix44 alloc] init]; }
- (double)backingScaleFactor { return 1; }
- (void)setCursor:(NSCursor *)cursor {}

@end
