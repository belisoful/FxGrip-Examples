// Random Frame Access: what the random frame access sample of DaVinci Resolve does. The picture is that of
// Temporal Blur.
//
// Shows an effect that chooses its input frames itself, in scheduleInputs, and blends them on the CPU. An
// FxPlug host gives a render only the frames asked for there: a render cannot ask for one more.
#import <AVFoundation/AVTime.h>
#import <FxGrip/FxGrip.h>

enum { kFramesBlend = 1, kFramesInterval = 2 };

@interface RandomFrameAccessPort : FxGripTileableEffect <FxGripRegisteredPlugin, FxGripTileableEffectCoderState>
@end

@implementation RandomFrameAccessPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Random Frame Access (Resolve Sample)",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Blends each frame with two it picks itself",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"FC67FCF6-1ED4-40AA-BEBC-D48E3A076403",
		@"version" : @1000,
	};
}

- (BOOL)addParametersWithError:(NSError **)error
{
	id<FxParameterCreationAPI_v5> api = self.apiManager.paramCreateAPIv5;
	return [api addFloatSliderWithName:@"Blend" parameterID:kFramesBlend defaultValue:0.5 parameterMin:0 parameterMax:1 sliderMin:0 sliderMax:1 delta:0.1 parameterFlags:kFxParameterFlag_DEFAULT]
		&& [api addIntSliderWithName:@"Interval" parameterID:kFramesInterval defaultValue:2 parameterMin:0 parameterMax:5 sliderMin:0 sliderMax:5 delta:1 parameterFlags:kFxParameterFlag_DEFAULT]
		&& [super addParametersWithError:error];
}

- (BOOL)pluginCoder:(NSCoder *)coder atTime:(CMTime)renderTime quality:(FxQuality)qualityLevel error:(NSError **)error
{
	// The timing API does not answer while the host schedules the inputs.
	[coder encodeCMTime:self.frameDuration forKey:@"frameDuration"];
	return YES;
}

- (BOOL)scheduleInputs:(NSArray<FxImageTileRequest *> **)inputs pluginCoder:(NSCoder *)coder atTime:(CMTime)renderTime error:(NSError **)error
{
	const CMTime frameDuration = [coder decodeCMTimeForKey:@"frameDuration"];
	const NSInteger interval = [coder decodeIntAtIndex:kFramesInterval];
	NSMutableArray<FxImageTileRequest *> *requests = [NSMutableArray array];
	for (NSNumber *offset in @[ @0, @(-interval), @(interval) ]) {
		const CMTime time = FxGripTimeByOffsettingFrames(renderTime, offset.integerValue, frameDuration);
		[requests addObject:[[FxImageTileRequest alloc] initWithSource:kFxImageTileRequestSourceEffectClip time:time includeFilters:YES parameterID:0]];
	}
	*inputs = requests;
	return YES;
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
				  sourceImages:(NSArray<FxImageTile *> *)sourceImages
				   pluginCoder:(NSCoder *)coder
						atTime:(CMTime)renderTime
						 error:(NSError **)error
{
	const float blend = [coder decodeDoubleAtIndex:kFramesBlend];
	FxGripTilePixels *output = [FxGripTilePixels pixelsForTile:destinationImage error:error];
	FxGripTilePixels *now = [FxGripTilePixels pixelsOfTile:sourceImages[0] error:error];
	if (output == nil || now == nil) {
		return NO;
	}
	// A frame outside the clip has no pixels, and stays nil: every pixel of nil is zero.
	FxGripTilePixels *before = sourceImages[1].ioSurface != nil ? [FxGripTilePixels pixelsOfTile:sourceImages[1] error:error] : nil;
	FxGripTilePixels *after = sourceImages[2].ioSurface != nil ? [FxGripTilePixels pixelsOfTile:sourceImages[2] error:error] : nil;
	[output forEachRow:^(simd_float4 *row, NSInteger left, NSInteger y, NSUInteger width) {
		for (NSUInteger i = 0; i < width; i++) {
			const NSInteger x = left + (NSInteger)i;
			const simd_float4 earlier = before != nil ? [before pixelAtX:x y:y] : simd_make_float4(0, 0, 0, 0);
			const simd_float4 later = after != nil ? [after pixelAtX:x y:y] : simd_make_float4(0, 0, 0, 0);
			// The frames lie over black in the order earlier, now, later, and each lets `blend` of what
			// is under it through.
			const simd_float4 under = (earlier * blend + [now pixelAtX:x y:y]) * (1 - blend);
			row[i] = under * blend + later * (1 - blend);
		}
	}];
	return [output writeToTile:destinationImage error:error];
}

@end
