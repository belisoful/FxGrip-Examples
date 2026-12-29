// Vector Scale: scales a motion picture, which has each pixel's motion in red (x) and green (y), in pixels.
//
// An FxPlug image has no planes beside its color, so the clip itself is the motion picture here.
#import <FxGrip/FxGrip.h>

@interface VectorScalePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation VectorScalePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Vector Scale",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Scales the motion vectors in a motion pass",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"B3BA6209-8122-4875-BAB1-32C7AC96658D",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"VectorScale";
}

@end
