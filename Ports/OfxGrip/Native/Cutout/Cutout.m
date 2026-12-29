// Cutout: keeps the part of its source inside a path the user draws in the viewer.
//
// Shows a path parameter, FxGripOSCPathPart, and a list of points in a shader. A press on the outline adds a
// point and drags it, a double click makes a corner smooth, and the Delete key removes the selected point.
#import <FxGrip/FxGrip.h>

enum { kCutoutPath = 1 };

static NSString *const kCutoutControlUUID = @"79272273-4C65-46E7-AFC3-0508304029F5";

@interface CutoutPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation CutoutPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Cutout",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Keeps what is inside a path",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"E1DF33E4-47E7-4881-A113-C87C83A82465",
		@"version" : @1000,
		@"osc" : @[ kCutoutControlUUID ],
	};
}

- (NSString *)shaderResourceName
{
	return @"Cutout";
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)time
{
	FxGripShaderValues *values = [super shaderValuesAtTime:time];
	FxGripPathData *path = (FxGripPathData *)[(FxGripCustomParameter *)self[kCutoutPath] valueAtTime:time];
	NSData *points = [path flattenedPointsWithSteps:16];
	const NSUInteger count = points.length / sizeof(CGPoint);
	NSMutableData *outline = [NSMutableData dataWithLength:count * sizeof(simd_float2)];
	for (NSUInteger i = 0; i < count; i++) {
		const CGPoint point = ((const CGPoint *)points.bytes)[i];
		((simd_float2 *)outline.mutableBytes)[i] = simd_make_float2((float)point.x, (float)point.y);
	}
	[values setData:outline forKey:@"outline"];
	[values setComponents:@[ @(count) ] forKey:@"count"];
	return values;
}

@end

@interface CutoutControlPort : FxGripOnScreenControl <FxGripRegisteredPlugin>
@end

@implementation CutoutControlPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Cutout Path",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"The path of Cutout",
		@"protocolNames" : @[ @"FxOnScreenControl" ],
		@"uuid" : kCutoutControlUUID,
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		[self addPart:[FxGripOSCPathPart pathPartWithID:1 pathParameterID:kCutoutPath options:FxGripOSCPathOptionsAll & ~FxGripOSCPathOptionBodyDrag]];
	}
	return self;
}

@end
