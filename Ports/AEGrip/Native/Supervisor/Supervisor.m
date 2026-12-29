// Supervisor: changes that follow a change. A menu sets a color, a checkbox sets a slider, and a mode hides the
// controls that only an advanced user needs and gives the other menu new entries.
//
// The shader's metadata says what each choice sets, hides, and shows. Only the new entries take code.
#import <FxGrip/FxGrip.h>

enum : FxParameterId {
	kMode = 1,
	kFlavor,
};

@interface SupervisorPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation SupervisorPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Supervisor",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Mixes the picture with a color of a menu that follows a mode",
		@"protocolNames" : @[ @"FxFilter" ],
		// Keeps the changed menu.
		kProPlugPlugInX_ManagedParameterDataProperty : @YES,
		@"uuid" : @"BB86241B-45B9-4E14-B02D-5D37C48C1234",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = NO;
		self.pixelTransformSupport = kFxPixelTransform_Full;
	}
	return self;
}

- (NSString *)shaderResourceName
{
	return @"Supervisor";
}

- (BOOL)manageMode:(FxParameterId)parameterID atTime:(CMTime)time error:(NSError **)error
{
	int mode = 0;
	if (![self.apiManager.paramGetAPIv6 getIntValue:&mode fromParameter:kMode atTime:time]) {
		return NO;
	}
	NSArray<NSString *> *flavors = mode == 1 ? @[ @"Pistachio", @"Blueberry", @"Licorice", @"Lemon" ] : @[ @"Chocolate", @"Strawberry", @"Sherbet" ];
	NSError *failure = [self.apiManager.dynamicParamAPIv3 setPopupMenuParameter:kFlavor entries:flavors defaultValue:0];
	if (failure != nil && error != NULL) {
		*error = failure;
	}
	return failure == nil;
}

@end
