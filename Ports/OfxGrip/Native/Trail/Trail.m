// Trail: averages the frames a shutter sees, in the channels the user picks.
//
// Shows the shutter of a motion blur. Trail.metal declares it, and FxGrip works out the samples and asks the
// host for their frames.
#import <FxGrip/FxGrip.h>

@interface TrailPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation TrailPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Trail",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Averages the frames a shutter sees",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"98CA1DFD-1C80-493F-8334-7502F76DD7A2",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Trail";
}

@end
