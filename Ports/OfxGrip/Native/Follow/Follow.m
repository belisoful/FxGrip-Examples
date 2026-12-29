// Follow: darkens everything but an object it follows.
//
// Shows object tracking. The user puts the region on the object in the viewer and clicks Track. The analysis
// pass keyframes the center of the light, which has the region's size. The Tracker parameter shows the
// tracker's options in the inspector, so there is no window for them.
#import <FxGrip/FxGrip.h>

enum { kFollowLowerLeft = 2, kFollowUpperRight = 3 };

static NSString *const kFollowControlUUID = @"E74EED69-5196-4856-B3AF-0238CC308BBE";

@interface FollowPort : FxGripShaderEffect <FxGripRegisteredPlugin, FxAnalyzer, FxCustomParameterViewHost_v2>
@end

@implementation FollowPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Follow",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Darkens everything but an object it follows",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"FDF278D5-05EB-4538-B248-02A28153E274",
		@"version" : @1000,
		@"osc" : @[ kFollowControlUUID ],
	};
}

- (NSString *)shaderResourceName
{
	return @"Follow";
}

@end

@interface FollowControlPort : FxGripObjectTrackerOSC <FxGripRegisteredPlugin>
@end

@implementation FollowControlPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Follow Region",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"The region of Follow",
		@"protocolNames" : @[ @"FxOnScreenControl" ],
		@"uuid" : kFollowControlUUID,
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		[self addTrackerRegionWithLowerLeftParameterID:kFollowLowerLeft upperRightParameterID:kFollowUpperRight angleParameterID:0];
	}
	return self;
}

@end
