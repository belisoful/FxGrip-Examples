// Wipe: a soft edge at an angle crosses the picture from the clip to another image.
//
// Shows an image well as a second input. FxPlug has no transitions, so this is a filter: the image well
// holds the picture that comes in, and the user animates Progress.
#import <FxGrip/FxGrip.h>

@interface WipePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation WipePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Wipe",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Wipes to another image along an angle",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"436D2719-3681-4078-BD4A-FCCD361B50C6",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Wipe";
}

@end
