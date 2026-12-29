// Noise: adds a random brightness to each pixel. The picture changes from frame to frame with the same
// parameters, which the host has to know. The number of the frame reaches the shader as a computed value.
#import <FxGrip/FxGrip.h>

@interface NoisePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation NoisePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Noise",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Adds a random brightness to each pixel",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"A1BD33E8-83A0-44A0-B3CD-B6C4190DDFC7",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = NO;
		self.variesWhenParamsAreStatic = YES;
	}
	return self;
}

- (NSString *)shaderResourceName
{
	return @"Noise";
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
	FxGripShaderValues *values = [super shaderValuesAtTime:renderTime];
	[values setDouble:[FxGripTimecode frameIndexForTime:renderTime frameDuration:self.frameDuration] forKey:@"frame"];
	return values;
}

@end
