// Vignette: darkens the corners with a Slang kernel.
//
// Shows FxGripKernelEffect. Vignette.slang declares the parameters and is the source of Vignette.metal
// and Vignette.json. After a change, make them again:
//   Scripts/fxgrip-slang.sh --entry vignette Vignette.slang
#import <FxGrip/FxGrip.h>

@interface VignettePort : FxGripKernelEffect <FxGripRegisteredPlugin>
@end

@implementation VignettePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Vignette",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Darkens the corners with a Slang kernel",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"10234A46-6F0B-4461-A0D5-1CF404A4D2C0",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Vignette";
}

@end
