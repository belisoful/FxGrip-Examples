// Exposure: brightens or darkens in stops, inside a mask and with a mix.
//
// Shows FxGripShaderEffect. Exposure.metal declares the parameters and the mask in a comment. FxGrip makes
// the controls, binds the values to the uniforms by name, and blends the result with the source.
#import <FxGrip/FxGrip.h>

@interface ExposurePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ExposurePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Exposure",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Brightens or darkens in stops, with a mask and a mix",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"19D48F04-28AE-4AB8-A29F-A6CFEBF69DA8",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Exposure";
}

@end
