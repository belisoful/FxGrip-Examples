#import "PortsHost.h"
#import <CoreVideo/CoreVideo.h>
#import <objc/runtime.h>

@interface PortsParameter : NSObject
@property (copy) NSString *kind;
@property (copy) NSString *name;
@property FxParameterFlags flags;
@property (strong) id value;
@property (copy) id (^animation)(CMTime time);
@end

@implementation PortsParameter
@end

@interface PortsHost ()
@property (strong) FxGripTileableEffect *effect;
@property (strong) NSMutableArray<NSNumber *> *parameterIDs;
@property (strong) NSMutableDictionary<NSNumber *, PortsParameter *> *parameters;
@property (strong) NSMutableDictionary<NSString *, id> *extraAPIs;
@property (strong) NSArray<FxImageTileRequest *> *requests;
@property FxRect sourceTile;
@property (strong) id<MTLDevice> device;
// A render has no parameter calls. Motion refuses them too.
@property BOOL rendering;
@end

@interface PortsHost ()
@property (nonatomic, assign) BOOL endedGroup;
@end

@implementation PortsHost

+ (instancetype)hostWithEffect:(Class)effectClass
{
	PortsHost *host = [[self alloc] init];
	host.effect = [[effectClass alloc] initWithAPIManager:(id)host];
	NSError *error = nil;
	XCTAssertTrue([host.effect addParametersWithError:&error], @"%@", error);
	if ([host.effect respondsToSelector:@selector(finishInitialSetup:)]) {
		XCTAssertTrue([host.effect finishInitialSetup:&error], @"%@", error);
	}
	return host;
}

- (instancetype)init
{
	self = [super init];
	if (self != nil) {
		_parameterIDs = [NSMutableArray array];
		_parameters = [NSMutableDictionary dictionary];
		_extraAPIs = [NSMutableDictionary dictionary];
		_frame = (FxRect){.left = 0, .bottom = 0, .right = 64, .top = 48};
		_scale = 1;
		_frameDuration = CMTimeMake(1, 30);
		_duration = CMTimeMake(10, 1);
		_pixelFormat = kCVPixelFormatType_128RGBAFloat;
		_device = MTLCreateSystemDefaultDevice();
		_requests = @[];
		_source = ^simd_float4(NSInteger x, NSInteger y) {
			return simd_make_float4(x / 64.0f, y / 48.0f, 0.25f, 1.0f);
		};
	}
	return self;
}

#pragma mark - APIs

- (id)apiForProtocol:(Protocol *)protocol
{
	id extra = self.extraAPIs[NSStringFromProtocol(protocol)];
	if (extra != nil) {
		return extra;
	}
	static NSArray<Protocol *> *own = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		own = @[@protocol(FxParameterCreationAPI_v5), @protocol(FxParameterRetrievalAPI_v6), @protocol(FxParameterSettingAPI_v5), @protocol(FxParameterSettingAPI_v6), @protocol(FxTimingAPI_v4)];
	});
	for (Protocol *candidate in own) {
		if (protocol_isEqual(candidate, protocol)) {
			return self.rendering ? nil : self;
		}
	}
	return nil;
}

- (void)setAPI:(id)api forProtocol:(Protocol *)protocol
{
	self.extraAPIs[NSStringFromProtocol(protocol)] = api;
}

- (BOOL)add:(NSString *)kind name:(NSString *)name parameter:(UInt32)parameterID value:(id)value flags:(FxParameterFlags)flags
{
	XCTAssertNil(self.parameters[@(parameterID)], @"Parameter ID %u is used twice", parameterID);
	XCTAssertTrue(parameterID >= 1 && parameterID <= 9998, @"Parameter ID %u is not allowed", parameterID);
	XCTAssertFalse(self.endedGroup && parameterID == 9998, @"FxPlug refuses the ID 9998 after the end of a group");
	PortsParameter *parameter = [[PortsParameter alloc] init];
	parameter.kind = kind;
	parameter.name = name;
	parameter.flags = flags;
	parameter.value = value;
	self.parameters[@(parameterID)] = parameter;
	[self.parameterIDs addObject:@(parameterID)];
	return YES;
}

- (id)value:(UInt32)parameterID at:(CMTime)time
{
	PortsParameter *parameter = self.parameters[@(parameterID)];
	return parameter.animation != nil ? parameter.animation(time) : parameter.value;
}

- (NSString *)kindOf:(UInt32)parameterID { return self.parameters[@(parameterID)].kind; }
- (NSString *)nameOf:(UInt32)parameterID { return self.parameters[@(parameterID)].name; }
- (FxParameterFlags)flagsOf:(UInt32)parameterID { return self.parameters[@(parameterID)].flags; }
- (id)valueOf:(UInt32)parameterID { return self.parameters[@(parameterID)].value; }

- (void)setValue:(id)value of:(UInt32)parameterID
{
	XCTAssertNotNil(self.parameters[@(parameterID)], @"No parameter has the ID %u", parameterID);
	self.parameters[@(parameterID)].value = value;
	self.parameters[@(parameterID)].animation = nil;
}

- (void)animate:(UInt32)parameterID with:(id (^)(CMTime))value
{
	XCTAssertNotNil(self.parameters[@(parameterID)], @"No parameter has the ID %u", parameterID);
	self.parameters[@(parameterID)].animation = value;
}

- (void)changeValue:(id)value of:(UInt32)parameterID
{
	[self setValue:value of:parameterID];
	NSError *error = nil;
	XCTAssertTrue([self.effect parameterChanged:parameterID atTime:kCMTimeZero error:&error], @"%@", error);
}

#pragma mark - FxParameterCreationAPI_v5

- (BOOL)addFloatSliderWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(double)defaultValue parameterMin:(double)min parameterMax:(double)max sliderMin:(double)sliderMin sliderMax:(double)sliderMax delta:(double)delta parameterFlags:(FxParameterFlags)flags
{
	XCTAssertTrue(defaultValue >= sliderMin && defaultValue <= sliderMax, @"Motion refuses %@, whose slider does not reach its default", name);
	return [self add:@"float" name:name parameter:parameterID value:@(defaultValue) flags:flags];
}

- (BOOL)addPercentSliderWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(double)defaultValue parameterMin:(double)min parameterMax:(double)max sliderMin:(double)sliderMin sliderMax:(double)sliderMax delta:(double)delta parameterFlags:(FxParameterFlags)flags
{
	XCTAssertTrue(defaultValue >= sliderMin && defaultValue <= sliderMax, @"Motion refuses %@, whose slider does not reach its default", name);
	return [self add:@"percent" name:name parameter:parameterID value:@(defaultValue) flags:flags];
}

- (BOOL)addIntSliderWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(int)defaultValue parameterMin:(int)min parameterMax:(int)max sliderMin:(int)sliderMin sliderMax:(int)sliderMax delta:(int)delta parameterFlags:(FxParameterFlags)flags
{
	XCTAssertTrue(defaultValue >= sliderMin && defaultValue <= sliderMax, @"Motion refuses %@, whose slider does not reach its default", name);
	return [self add:@"int" name:name parameter:parameterID value:@(defaultValue) flags:flags];
}

- (BOOL)addToggleButtonWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(BOOL)defaultValue parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"bool" name:name parameter:parameterID value:@(defaultValue) flags:flags];
}

// The host takes degrees here and gives radians back.
- (BOOL)addAngleSliderWithName:(NSString *)name parameterID:(UInt32)parameterID defaultDegrees:(double)defaultDegrees parameterMinDegrees:(double)min parameterMaxDegrees:(double)max parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"angle" name:name parameter:parameterID value:@(defaultDegrees * M_PI / 180) flags:flags];
}

- (BOOL)addColorParameterWithName:(NSString *)name parameterID:(UInt32)parameterID defaultRed:(double)red defaultGreen:(double)green defaultBlue:(double)blue parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"color" name:name parameter:parameterID value:@[@(red), @(green), @(blue), @1] flags:flags];
}

- (BOOL)addColorParameterWithName:(NSString *)name parameterID:(UInt32)parameterID defaultRed:(double)red defaultGreen:(double)green defaultBlue:(double)blue defaultAlpha:(double)alpha parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"color" name:name parameter:parameterID value:@[@(red), @(green), @(blue), @(alpha)] flags:flags];
}

- (BOOL)addPointParameterWithName:(NSString *)name parameterID:(UInt32)parameterID defaultX:(double)x defaultY:(double)y parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"point" name:name parameter:parameterID value:@[@(x), @(y)] flags:flags];
}

- (BOOL)addPopupMenuWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(UInt32)defaultValue menuEntries:(NSArray *)entries parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"popup" name:name parameter:parameterID value:@(defaultValue) flags:flags];
}

- (BOOL)addImageReferenceWithName:(NSString *)name parameterID:(UInt32)parameterID parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"image" name:name parameter:parameterID value:nil flags:flags];
}

- (BOOL)addCustomParameterWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(NSObject<NSSecureCoding, NSCopying> *)defaultValue parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"custom" name:name parameter:parameterID value:defaultValue flags:flags];
}

- (BOOL)startParameterSubGroup:(NSString *)name parameterID:(UInt32)parameterID parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"group" name:name parameter:parameterID value:nil flags:flags];
}

- (BOOL)endParameterSubGroup
{
	self.endedGroup = YES;
	return YES;
}

- (BOOL)addStringParameterWithName:(NSString *)name parameterID:(UInt32)parameterID defaultValue:(NSString *)defaultValue parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"string" name:name parameter:parameterID value:defaultValue flags:flags];
}

- (BOOL)addPathPickerWithName:(NSString *)name parameterID:(UInt32)parameterID parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"path" name:name parameter:parameterID value:nil flags:flags];
}

- (BOOL)addPushButtonWithName:(NSString *)name parameterID:(UInt32)parameterID selector:(SEL)selector parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"button" name:name parameter:parameterID value:NSStringFromSelector(selector) flags:flags];
}

- (BOOL)addHelpButtonWithName:(NSString *)name parameterID:(UInt32)parameterID selector:(SEL)selector parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"help" name:name parameter:parameterID value:NSStringFromSelector(selector) flags:flags];
}

- (BOOL)addFontMenuWithName:(NSString *)name parameterID:(UInt32)parameterID fontName:(NSString *)fontName parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"font" name:name parameter:parameterID value:fontName flags:flags];
}

- (BOOL)addHistogramWithName:(NSString *)name parameterID:(UInt32)parameterID parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"histogram" name:name parameter:parameterID value:nil flags:flags];
}

- (BOOL)addGradientWithName:(NSString *)name parameterID:(UInt32)parameterID parameterFlags:(FxParameterFlags)flags
{
	return [self add:@"gradient" name:name parameter:parameterID value:nil flags:flags];
}

#pragma mark - FxParameterRetrievalAPI_v6

- (BOOL)getFloatValue:(double *)value fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	id number = [self value:parameterID at:time];
	if (![number isKindOfClass:NSNumber.class]) {
		return NO;
	}
	*value = [number doubleValue];
	return YES;
}

- (BOOL)getIntValue:(int *)value fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	double number = 0;
	BOOL found = [self getFloatValue:&number fromParameter:parameterID atTime:time];
	*value = found ? (int)number : *value;
	return found;
}

- (BOOL)getBoolValue:(BOOL *)value fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	double number = 0;
	BOOL found = [self getFloatValue:&number fromParameter:parameterID atTime:time];
	*value = found ? number != 0 : *value;
	return found;
}

- (BOOL)getRedValue:(double *)red greenValue:(double *)green blueValue:(double *)blue fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	double alpha = 0;
	return [self getRedValue:red greenValue:green blueValue:blue alphaValue:&alpha fromParameter:parameterID atTime:time];
}

- (BOOL)getRedValue:(double *)red greenValue:(double *)green blueValue:(double *)blue alphaValue:(double *)alpha fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	NSArray<NSNumber *> *color = [self value:parameterID at:time];
	if (![color isKindOfClass:NSArray.class] || color.count < 3) {
		return NO;
	}
	*red = color[0].doubleValue;
	*green = color[1].doubleValue;
	*blue = color[2].doubleValue;
	*alpha = color.count > 3 ? color[3].doubleValue : 1;
	return YES;
}

- (BOOL)getXValue:(double *)x YValue:(double *)y fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	NSArray<NSNumber *> *point = [self value:parameterID at:time];
	if (![point isKindOfClass:NSArray.class] || point.count != 2) {
		return NO;
	}
	*x = point[0].doubleValue;
	*y = point[1].doubleValue;
	return YES;
}

- (BOOL)getParameterFlags:(FxParameterFlags *)flags fromParameter:(UInt32)parameterID
{
	*flags = self.parameters[@(parameterID)].flags;
	return self.parameters[@(parameterID)] != nil;
}

- (BOOL)getStringParameterValue:(NSString **)string fromParameter:(UInt32)parameterID
{
	*string = [self valueOf:parameterID];
	return *string != nil;
}

- (BOOL)getCustomParameterValue:(NSObject<NSSecureCoding, NSCopying> **)value fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	NSObject<NSSecureCoding, NSCopying> *stored = [self value:parameterID at:time];
	if (stored == nil) {
		return NO;
	}
	// As the host does, it gives nil and no error when the reader does not name the classes.
	NSSet<Class> *classes = [self.reader ?: self.effect classesForCustomParameterID:parameterID];
	NSData *data = [NSKeyedArchiver archivedDataWithRootObject:stored requiringSecureCoding:YES error:NULL];
	*value = classes == nil ? nil : [NSKeyedUnarchiver unarchivedObjectOfClasses:classes fromData:data error:NULL];
	return YES;
}

- (BOOL)getPathID:(FxPathID *)pathID fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	*pathID = (__bridge FxPathID)[self value:parameterID at:time];
	return *pathID != NULL;
}

- (BOOL)getFontName:(NSString **)fontName fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	*fontName = [self value:parameterID at:time];
	return *fontName != nil;
}

- (BOOL)getHistogramBlackIn:(double *)blackIn BlackOut:(double *)blackOut WhiteIn:(double *)whiteIn WhiteOut:(double *)whiteOut Gamma:(double *)gamma forChannel:(FxHistogramChannel)channel fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	return NO;
}

- (BOOL)getGradientSamples:(void *)samples numSamples:(NSUInteger)count depth:(FxDepth)depth fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	return NO;
}

#pragma mark - FxParameterSettingAPI_v6

- (BOOL)store:(id)value in:(UInt32)parameterID
{
	PortsParameter *parameter = self.parameters[@(parameterID)];
	parameter.value = value;
	return parameter != nil;
}

- (BOOL)setFloatValue:(double)value toParameter:(UInt32)parameterID atTime:(CMTime)time { return [self store:@(value) in:parameterID]; }
- (BOOL)setIntValue:(int)value toParameter:(UInt32)parameterID atTime:(CMTime)time { return [self store:@(value) in:parameterID]; }
- (BOOL)setBoolValue:(BOOL)value toParameter:(UInt32)parameterID atTime:(CMTime)time { return [self store:@(value) in:parameterID]; }
- (BOOL)setStringParameterValue:(NSString *)string toParameter:(UInt32)parameterID { return [self store:string in:parameterID]; }
- (BOOL)setCustomParameterValue:(NSObject<NSSecureCoding, NSCopying> *)value toParameter:(UInt32)parameterID atTime:(CMTime)time { return [self store:value in:parameterID]; }
- (BOOL)setPathID:(FxPathID)pathID toParameter:(UInt32)parameterID atTime:(CMTime)time { return [self store:(__bridge id)pathID in:parameterID]; }

- (BOOL)setRedValue:(double)red greenValue:(double)green blueValue:(double)blue toParameter:(UInt32)parameterID atTime:(CMTime)time
{
	return [self store:@[@(red), @(green), @(blue), @1] in:parameterID];
}

- (BOOL)setRedValue:(double)red greenValue:(double)green blueValue:(double)blue alphaValue:(double)alpha toParameter:(UInt32)parameterID atTime:(CMTime)time
{
	return [self store:@[@(red), @(green), @(blue), @(alpha)] in:parameterID];
}

- (BOOL)setXValue:(double)x YValue:(double)y toParameter:(UInt32)parameterID atTime:(CMTime)time
{
	return [self store:@[@(x), @(y)] in:parameterID];
}

- (BOOL)setParameterFlags:(FxParameterFlags)flags toParameter:(UInt32)parameterID
{
	self.parameters[@(parameterID)].flags = flags;
	return self.parameters[@(parameterID)] != nil;
}

- (BOOL)addFlags:(FxParameterFlags)flags toParameter:(UInt32)parameterID
{
	return [self setParameterFlags:[self flagsOf:parameterID] | flags toParameter:parameterID];
}

- (BOOL)removeFlags:(FxParameterFlags)flags fromParameter:(UInt32)parameterID
{
	return [self setParameterFlags:[self flagsOf:parameterID] & ~flags toParameter:parameterID];
}

- (BOOL)setHistogramBlackIn:(double)blackIn blackOut:(double)blackOut whiteIn:(double)whiteIn whiteOut:(double)whiteOut gamma:(double)gamma forChannel:(FxHistogramChannel)channel fromParameter:(UInt32)parameterID atTime:(CMTime)time
{
	return NO;
}

#pragma mark - FxTimingAPI_v4

// The effect starts at the start of the timeline, so every kind of time is the same.
- (void)frameDuration:(CMTime *)duration { *duration = self.frameDuration; }
- (void)sampleDuration:(CMTime *)duration { *duration = self.frameDuration; }
- (void)startTimeForEffect:(CMTime *)start { *start = kCMTimeZero; }
- (void)durationTimeForEffect:(CMTime *)duration { *duration = self.duration; }
- (void)startTimeOfInputToFilter:(CMTime *)start { *start = kCMTimeZero; }
- (void)durationTimeOfInputToFilter:(CMTime *)duration { *duration = self.duration; }
- (void)startTime:(CMTime *)start ofImageParameter:(UInt32)parameterID { *start = kCMTimeZero; }
- (void)durationTime:(CMTime *)duration ofImageParameter:(UInt32)parameterID { *duration = self.duration; }
- (void)inPointTimeOfTimelineForEffect:(CMTime *)start { *start = kCMTimeZero; }
- (void)outPointTimeOfTimelineForEffect:(CMTime *)end { *end = self.duration; }
- (void)timelineTime:(CMTime *)timeline fromInputTime:(CMTime)time { *timeline = time; }
- (void)timelineTime:(CMTime *)timeline fromImageTime:(CMTime)time forParameterID:(UInt32)parameterID { *timeline = time; }
- (void)inputTime:(CMTime *)input fromTimelineTime:(CMTime)time { *input = time; }
- (void)imageTime:(CMTime *)image forParameterID:(UInt32)parameterID fromTimelineTime:(CMTime)time { *image = time; }
- (FxFieldOrder)fieldOrderForInputToFilter:(id<FxTileableEffect>)filter { return kFxFieldOrder_PROGRESSIVE; }
- (NSUInteger)timelineFpsNumeratorForEffect:(id<FxTileableEffect>)effect { return (NSUInteger)self.frameDuration.timescale; }
- (NSUInteger)timelineFpsDenominatorForEffect:(id<FxTileableEffect>)effect { return (NSUInteger)self.frameDuration.value; }

#pragma mark - Rendering

// Not every generator is a FxGripTileableGenerator: FxGripShaderGenerator and FxGripMLImageGenerator are
// not. The host knows the kind from the registration record.
- (BOOL)isGenerator
{
	Class effectClass = self.effect.class;
	NSDictionary *record = nil;
	if ([effectClass respondsToSelector:@selector(registeredPlugInInformation:)]) {
		record = [effectClass registeredPlugInInformation:(id)NSNull.null];
	}
	NSArray<NSString *> *protocols = [record isKindOfClass:NSDictionary.class] ? record[@"protocolNames"] : nil;
	return protocols != nil ? [protocols containsObject:@"FxGenerator"] : [self.effect isKindOfClass:FxGripTileableGenerator.class];
}

- (FxRect)scaled:(FxRect)rect
{
	return (FxRect){
		.left = (SInt32)floor(rect.left * self.scale), .bottom = (SInt32)floor(rect.bottom * self.scale),
		.right = (SInt32)ceil(rect.right * self.scale), .top = (SInt32)ceil(rect.top * self.scale),
	};
}

- (FxImageTile *)tileWithImage:(FxRect)image tile:(FxRect)bounds
{
	FxImageTile *tile = [FxImageTile stubTileWithPixelBounds:bounds pixelFormat:self.pixelFormat device:self.device];
	tile.imagePixelBounds = image;
	tile.pixelTransform = [FxMatrix44 stubMatrixWithScale:self.scale];
	tile.inversePixelTransform = [FxMatrix44 stubMatrixWithScale:1 / self.scale];
	return tile;
}

- (FxGripTilePixels *)renderFrame:(NSInteger)frame
{
	return [self renderAtTime:CMTimeMultiply(self.frameDuration, (int32_t)frame)];
}

- (FxGripTilePixels *)renderAtTime:(CMTime)time
{
	return [self renderAtTime:time tile:kFxRect_Infinite];
}

- (FxGripTilePixels *)renderAtTime:(CMTime)time tile:(FxRect)part
{
	NSError *error = nil;
	NSData *state = nil;
	if (![self.effect pluginState:&state atTime:time quality:kFxQuality_HIGH error:&error]) {
		XCTFail(@"pluginState: %@", error);
		return nil;
	}
	self.rendering = YES;
	FxGripTilePixels *pixels = [self renderWithState:state atTime:time tile:part error:&error];
	self.rendering = NO;
	XCTAssertNotNil(pixels, @"%@", error);
	return pixels;
}

- (FxGripTilePixels *)renderWithState:(NSData *)state atTime:(CMTime)time tile:(FxRect)part error:(NSError **)error
{
	const BOOL generator = self.isGenerator;
	NSArray<FxImageTileRequest *> *requests = nil;
	if ([self.effect respondsToSelector:@selector(scheduleInputs:withPluginState:atTime:error:)]) {
		if (![self.effect scheduleInputs:&requests withPluginState:state atTime:time error:error]) {
			return nil;
		}
	}
	// An effect that names no inputs gets its clip.
	if (requests == nil && !generator) {
		requests = @[[[FxImageTileRequest alloc] initWithSource:kFxImageTileRequestSourceEffectClip time:time includeFilters:YES parameterID:0]];
	}
	self.requests = requests ?: @[];

	const FxRect image = [self scaled:self.frame];
	NSMutableArray<FxImageTile *> *sources = [NSMutableArray array];
	for (FxImageTileRequest *request in self.requests) {
		FxImageTile *tile = [self tileWithImage:image tile:image];
		tile.imageSource = request.source;
		tile.parameterID = request.parameterID;
		tile.mediaTime = request.requestTime;
		PortsPixels picture = (self.sourceForRequest != nil ? self.sourceForRequest(request) : nil) ?: self.source;
		FxGripTilePixels *pixels = [FxGripTilePixels pixelsForTile:tile error:error];
		const double scale = self.scale;
		[pixels forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger width) {
			for (NSUInteger i = 0; i < width; i++) {
				row[i] = picture((NSInteger)((left + (NSInteger)i) / scale), (NSInteger)(y / scale));
			}
		}];
		if (![pixels writeToTile:tile error:error]) {
			return nil;
		}
		[sources addObject:tile];
	}

	FxRect output = image;
	FxImageTile *destination = [self tileWithImage:image tile:image];
	if (![self.effect destinationImageRect:&output sourceImages:sources destinationImage:destination pluginState:state atTime:time error:error]) {
		return nil;
	}
	FxRect tile = {.left = MAX(output.left, part.left), .bottom = MAX(output.bottom, part.bottom), .right = MIN(output.right, part.right), .top = MIN(output.top, part.top)};
	destination = [self tileWithImage:output tile:tile];
	for (NSUInteger i = 0; i < sources.count; i++) {
		FxRect needed = kFxRect_Empty;
		if (![self.effect sourceTileRect:&needed sourceImageIndex:i sourceImages:sources destinationTileRect:tile destinationImage:destination pluginState:state atTime:time error:error]) {
			return nil;
		}
		if (i == 0) {
			self.sourceTile = needed;
		}
	}
	if (![self.effect renderDestinationImage:destination sourceImages:sources pluginState:state atTime:time error:error]) {
		return nil;
	}
	return [FxGripTilePixels pixelsOfTile:destination error:error];
}

@end
