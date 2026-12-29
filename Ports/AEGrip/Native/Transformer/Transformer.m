// Transformer: blends the image with a color and lays a second image over its middle in the mode Difference.
//
// FxPlug cannot preset an image well to the effect's own image. An empty well stands for it here.
#import <FxGrip/FxGrip.h>

@interface TransformerPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation TransformerPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Transformer",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Blends with a color and lays a second image over it",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"6F6A63DA-CA66-4751-8068-85E878AF9C16",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Transformer";
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
	FxGripShaderValues *values = [super shaderValuesAtTime:renderTime];
	[values setComponents:@[ @0.5, @0.5 ] forKey:@"middle"];
	return values;
}

@end
