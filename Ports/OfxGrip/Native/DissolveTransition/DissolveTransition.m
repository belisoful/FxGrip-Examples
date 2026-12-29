// Dissolve: what the dissolve sample of DaVinci Resolve does.
//
// FxPlug has no transitions, so this is a filter: the image well holds the picture that comes in, and the
// user animates Progress.
#import <FxGrip/FxGrip.h>

@interface DissolveTransitionPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation DissolveTransitionPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Dissolve (Resolve Sample)",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Dissolves to another image",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"4A01B49F-6CDE-4414-A201-1312584E17EA",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"DissolveTransition";
}

@end
