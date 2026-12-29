// PathMaster: fills a mask with a color and lays the picture over it.
//
// Shows a path parameter, and data that each applied effect keeps in the project: how often the user changed the
// color. The host draws no mask for an effect. FxGrip keeps the path's points for the render and fills its outline
// with a soft edge.
#import <FxGrip/FxGrip.h>

enum : FxParameterId {
	kPath = 1,
	kFill,
	kFeatherX,
	kFeatherY,
	kInvert,
	kOpacity,
};

static NSString *const kChanges = @"changes";

@interface PathMasterPort : FxGripTileableEffect <FxGripRegisteredPlugin, FxGripTileableEffectCoderState>
@end

@implementation PathMasterPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"PathMaster",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Fills a mask with a color behind the picture",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"3CCC92E1-D42C-47F8-A779-02B26EA268B4",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = NO;
		self.desiredProcessingColorInfo = kFxImageColorInfo_RGB_GAMMA_VIDEO;
	}
	return self;
}

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
	NSMutableArray<NSDictionary *> *configuration = [super parametersConfiguration];
	[configuration addObjectsFromArray:@[
		@{@"id" : @(kPath), @"type" : @"path", @"name" : @"Path"},
		@{@"id" : @(kFill), @"type" : @"rgb", @"name" : @"Color", @"default" : @{@"red" : @1, @"green" : @0, @"blue" : @0}, @"selector" : @"manageColor"},
		@{@"id" : @(kFeatherX), @"type" : @"float", @"name" : @"X Feather", @"default" : @100, @"minimum" : @0, @"maximum" : @100},
		@{@"id" : @(kFeatherY), @"type" : @"float", @"name" : @"Y Feather", @"default" : @100, @"minimum" : @0, @"maximum" : @100},
		@{@"id" : @(kInvert), @"type" : @"toggle", @"name" : @"Invert", @"default" : @NO},
		@{@"id" : @(kOpacity), @"type" : @"percent", @"name" : @"Opacity", @"default" : @1, @"minimum" : @0, @"maximum" : @1},
	]];
	return configuration;
}

// FxGrip keeps the number with the project.
- (BOOL)manageColor:(FxParameterId)parameterID atTime:(CMTime)time error:(NSError **)error
{
	id<NSSecureCoding, NSCopying> changes = nil;
	id<FxGripMetaAPI_v1> meta = self.apiManager.metaAPIv1;
	[meta getMeta:&changes forKey:kChanges fromParameter:kFill];
	[meta setMeta:@([(NSNumber *)changes unsignedIntegerValue] + 1) forKey:kChanges toParameter:kFill];
	return YES;
}

- (BOOL)pluginCoder:(NSCoder *)coder atTime:(CMTime)renderTime quality:(FxQuality)quality error:(NSError **)error
{
	return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
				  sourceImages:(NSArray<FxImageTile *> *)sourceImages
				   pluginCoder:(NSCoder *)coder
						atTime:(CMTime)renderTime
						 error:(NSError **)error
{
	FxGripColor fill = {0};
	FxGripTilePixels *source = [FxGripTilePixels pixelsOfTile:sourceImages[0] error:error];
	FxGripTilePixels *output = [FxGripTilePixels pixelsForTile:destinationImage error:error];
	if (![coder decodeColor:&fill atIndex:kFill] || source == nil || output == nil) {
		return NO;
	}
	const simd_float3 color = simd_make_float3(fill.red, fill.green, fill.blue);
	const BOOL inverts = [coder decodeBoolAtIndex:kInvert];
	const float opacity = [coder decodeDoubleAtIndex:kOpacity];

	// An open path covers nothing, and neither does its inverse.
	FxGripPathData *path = [coder decodePathAtIndex:kPath];
	const BOOL fills = path.closed;
	const FxRect tile = output.bounds;
	const NSUInteger columns = FxGripRectWidth(tile);
	NSMutableData *coverage = [NSMutableData dataWithLength:columns * FxGripRectHeight(tile) * sizeof(float)];
	if (fills) {
		NSMutableData *outline = [[path flattenedPointsWithSteps:16] mutableCopy];
		CGPoint *points = outline.mutableBytes;
		const NSUInteger count = outline.length / sizeof(CGPoint);
		for (NSUInteger i = 0; i < count; i++) {
			points[i] = [destinationImage pixelPointFromImagePoint:points[i]];
		}
		const simd_float2 scale = destinationImage.pixelScale;
		const CGSize feather = {[coder decodeDoubleAtIndex:kFeatherX] * scale.x, [coder decodeDoubleAtIndex:kFeatherY] * scale.y};
		FxGripPathFillCoverage(points, count, feather, tile.left, tile.bottom, columns, FxGripRectHeight(tile), coverage.mutableBytes);
	}
	const float *covers = coverage.bytes;

	[output forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger width) {
		for (NSUInteger i = 0; i < width; i++) {
			const NSInteger x = left + (NSInteger)i;
			float cover = covers[(y - tile.bottom) * columns + (x - tile.left)];
			cover = fills ? (inverts ? 1 - cover : cover) * opacity : 0;
			// Half the color over the picture, and the color alone where the picture is transparent.
			const simd_float4 under = [source pixelAtX:x y:y];
			const float behind = cover * (1 - under.w);
			const float alpha = under.w + behind;
			row[i] = simd_make_float4((under.xyz + color * behind + color * alpha) / 2, alpha);
		}
	}];
	return [output writeToTile:destinationImage error:error];
}

@end
