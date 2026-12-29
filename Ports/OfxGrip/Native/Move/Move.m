// Move: translates, turns, scales, and skews the picture.
//
// Shows a placement of the clip in Move.metal, from which FxGrip works out the size of the output and the
// part of the clip each tile needs, and an on-screen control made of FxGrip's own parts.
#import <FxGrip/FxGrip.h>

enum { kMoveRotate = 3, kMoveScaleX, kMoveScaleY, kMoveUniform, kMoveSkewX, kMoveSkewY, kMoveCenter };

static NSString *const kMoveControlUUID = @"9C4F06AE-C7F8-4F2D-804B-293EAA1901DE";

@interface MovePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation MovePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Move",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Translates, turns, scales, and skews the picture",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"DFFBC37F-8913-4460-A273-5B03C436BC2A",
		@"version" : @1000,
		@"osc" : @[ kMoveControlUUID ],
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = YES;
	}
	return self;
}

- (NSString *)shaderResourceName
{
	return @"Move";
}

- (double)numberOf:(FxParameterId)parameterID atTime:(CMTime)time
{
	return [(FxGripFloatParameter *)self[parameterID] valueAtTime:time];
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)time
{
	const double scaleX = [self numberOf:kMoveScaleX atTime:time];
	const double scaleY = [(FxGripToggleParameter *)self[kMoveUniform] valueAtTime:time] ? scaleX : [self numberOf:kMoveScaleY atTime:time];
	const double skewX = [self numberOf:kMoveSkewX atTime:time], skewY = [self numberOf:kMoveSkewY atTime:time];
	FxGripShaderValues *values = [super shaderValuesAtTime:time];
	[values setComponents:@[ @(scaleX), @(scaleY) ] forKey:@"scale"];
	// The cubic filter draws two pixels beyond the edge of the picture. At quarter resolution they are eight
	// units of the image, and the move can stretch them.
	[values setDouble:8 * hypot(hypot(scaleX, scaleY * skewX), hypot(scaleX * skewY, scaleY)) forKey:@"reach"];
	return values;
}

@end

// A dial that turns the picture, around a handle that moves its center.
@interface MoveControlPort : FxGripOnScreenControl <FxGripRegisteredPlugin>
@end

@implementation MoveControlPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Move Control",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"The handles of Move",
		@"protocolNames" : @[ @"FxOnScreenControl" ],
		@"uuid" : kMoveControlUUID,
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		[self addPart:[FxGripOSCAngleDialPart partWithID:1 centerParameterID:kMoveCenter angleParameterID:kMoveRotate]];
		[self addPart:[FxGripOSCPointHandlePart partWithID:2 parameterID:kMoveCenter]];
	}
	return self;
}

@end
