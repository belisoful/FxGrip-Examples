// Light Leak: a model that makes a whole clip, once, in a file, and an effect that adds it to the source.
//
// Shows FxGripMLVideoEffect. It runs the backend on a queue of its own after a click on Make Clip, shows
// the source until the clip is there, and saves where the clip is in the document.
#import <FxGrip/FxGrip.h>

enum { kLightLeakMake = 1 };

// The clip file: images of 32-bit float RGBA, one after the other.
static const int kLeakWidth = 64, kLeakHeight = 36, kLeakFrames = 48;
static const NSUInteger kLeakFrameBytes = 64 * 36 * sizeof(simd_float4);

@interface LightLeakPort : FxGripMLVideoEffect <FxGripRegisteredPlugin>
@end

@implementation LightLeakPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Light Leak",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Adds a warm glow that an inference backend makes",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"BEE51907-A620-4C2E-B749-A6D3069555CA",
		@"version" : @1000,
	};
}

// Writes a warm glow that crosses the frame.
static NSDictionary<NSString *, id> *MakeLeak(FxGripInferenceRequest *request, NSError **error)
{
	NSMutableData *clip = [NSMutableData dataWithCapacity:kLeakFrames * kLeakFrameBytes];
	for (int frame = 0; frame < kLeakFrames; frame++) {
		const double center = (double)frame / (kLeakFrames - 1);
		for (int y = 0; y < kLeakHeight; y++) {
			for (int x = 0; x < kLeakWidth; x++) {
				const double d = (x + 0.5) / kLeakWidth - center;
				const float glow = (float)exp(-d * d * 24);
				const simd_float4 pixel = simd_make_float4(glow, glow * 0.45f, glow * 0.1f, 1);
				[clip appendBytes:&pixel length:sizeof(pixel)];
			}
		}
	}
	NSURL *file = [request inputForKey:@"file"];
	return [clip writeToURL:file options:NSDataWritingAtomic error:error] ? @{@"video" : file} : nil;
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.desiredProcessingColorInfo = kFxImageColorInfo_RGB_GAMMA_VIDEO;
	}
	return self;
}

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
	NSMutableArray<NSDictionary *> *parameters = [super parametersConfiguration];
	[parameters addObject:@{ @"id" : @(kLightLeakMake), @"type" : @"button", @"name" : @"Make Clip" }];
	return parameters;
}

- (id<FxGripInferenceBackend>)defaultInferenceBackend
{
	return [FxGripBlockBackend backendWithIdentifier:@"example.leak" block:^NSDictionary<NSString *, id> *(FxGripInferenceRequest *request, NSError **error) {
		return MakeLeak(request, error);
	}];
}

- (BOOL)parameterClicked:(FxParameterId)parameterID
{
	if (parameterID == kLightLeakMake) {
		[self beginGenerationAtTime:[FxGripOOBParameterAccess access:self].currentTime];
		return YES;
	}
	return [super parameterClicked:parameterID];
}

// The clip is with the project's media, where it outlives the session.
- (NSDictionary<NSString *, id> *)generationInputsAtTime:(CMTime)time
{
	NSURL *folder = self.projectMediaFolder ?: NSFileManager.defaultManager.temporaryDirectory;
	return @{@"file" : [folder URLByAppendingPathComponent:@"LightLeak.raw"]};
}

- (BOOL)pluginCoder:(NSCoder *)coder atTime:(CMTime)renderTime quality:(FxQuality)qualityLevel error:(NSError **)error
{
	const CMTime intoClip = CMTimeSubtract(renderTime, self.inputStartTime);
	[coder encodeInt64:[FxGripTimecode frameIndexForTime:intoClip frameDuration:self.frameDuration] forKey:@"frame"];
	return [super pluginCoder:coder atTime:renderTime quality:qualityLevel error:error];
}

// Adds a frame of the clip to the source. The clip repeats. Without the file the source shows.
- (BOOL)renderFrameFromGeneratedClip:(NSURL *)file
						  sourceTile:(FxImageTile *)sourceTile
				   toDestinationTile:(FxImageTile *)destinationTile
						 pluginCoder:(NSCoder *)coder
							  atTime:(CMTime)time
							   error:(NSError **)error
{
	const int64_t frame = [coder decodeInt64ForKey:@"frame"];
	NSData *clip = [NSData dataWithContentsOfURL:file options:NSDataReadingMappedIfSafe error:NULL];
	if (clip.length < kLeakFrames * kLeakFrameBytes) {
		return NO;
	}
	__attribute__((objc_precise_lifetime)) NSData *mapped = clip;
	const simd_float4 *leak = (const simd_float4 *)mapped.bytes + (frame % kLeakFrames + kLeakFrames) % kLeakFrames * kLeakWidth * kLeakHeight;
	FxGripTilePixels *source = [FxGripTilePixels pixelsOfTile:sourceTile error:error];
	FxGripTilePixels *output = [FxGripTilePixels pixelsForTile:destinationTile error:error];
	if (source == nil || output == nil) {
		return NO;
	}
	const FxRect image = destinationTile.imagePixelBounds;
	[output forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger width) {
		const NSInteger ly = MIN(MAX((y - image.bottom) * kLeakHeight / FxGripRectHeight(image), 0), kLeakHeight - 1);
		for (NSUInteger i = 0; i < width; i++) {
			const NSInteger x = left + (NSInteger)i;
			const NSInteger lx = MIN(MAX((x - image.left) * kLeakWidth / FxGripRectWidth(image), 0), kLeakWidth - 1);
			const simd_float4 color = [source pixelAtX:x y:y];
			row[i] = simd_make_float4(color.xyz + leak[ly * kLeakWidth + lx].xyz * color.w, color.w);
		}
	}];
	return [output writeToTile:destinationTile error:error];
}

@end
