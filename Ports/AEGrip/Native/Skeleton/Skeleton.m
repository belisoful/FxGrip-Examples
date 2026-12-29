// Skeleton: adds light to every channel. The least an effect needs: a name, and a shader that declares two
// parameters and works a pixel out.
#import <FxGrip/FxGrip.h>

@interface SkeletonPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation SkeletonPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Skeleton",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Adds light to every channel",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"2F5E3B0E-51D3-4B5C-8B1B-7A0C1C6C9A01",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Skeleton";
}

@end
