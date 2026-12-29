// Paramarama: a control of nearly every kind. The first one sharpens the picture, and the button writes to a status
// line, because FxPlug has no message box.
//
// FxPlug has no point in space. A point and a slider for its depth stand in. A button shows its own name, so the
// name is what the original writes on it.
#import <BEFoundation/BEFoundation.h>
#import <FxGrip/FxGrip.h>

static const FxParameterId kMessage = 10;

@interface ParamaramaPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ParamaramaPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Paramarama",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Shows a control of each kind and sharpens",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"417BCD7F-D16A-4133-A02E-6244DCDBD7F7",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = NO;
	}
	return self;
}

- (NSString *)shaderResourceName
{
	return @"Paramarama";
}

- (void)clickPressMe
{
	[(FxGripStatusParameter *)self[kMessage] setText:@"The button was pressed." state:BEDotStateOk];
}

@end
