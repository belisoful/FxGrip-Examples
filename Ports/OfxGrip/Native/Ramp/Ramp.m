// Ramp: a generator that runs from one color at the bottom to another at the top.
//
// Shows FxGripShaderGenerator. Ramp.metal declares the two colors and draws the picture.
#import <FxGrip/FxGrip.h>

@interface RampPort : FxGripShaderGenerator <FxGripRegisteredPlugin>
@end

@implementation RampPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Ramp",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Runs from one color at the bottom to another at the top",
		@"protocolNames" : @[ @"FxGenerator" ],
		@"uuid" : @"C76510C2-FE08-4F23-AE40-A2F7EB2AA5C0",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Ramp";
}

@end
