// SmartyPants: inverts a channel of one of three color models, or the alpha. The menu has lines between its
// groups.
//
// The original reads the color of pixels with no alpha when it inverts the alpha. A premultiplied pixel has lost
// that color, so such a pixel turns black here. Flags that depend on the parameters and the background color of
// the composition, which the original also shows, have no counterpart in FxPlug.
#import <FxGrip/FxGrip.h>

@interface SmartyPantsPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation SmartyPantsPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"SmartyPants",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Inverts a channel of one of three color models",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"995D99D6-2FA1-4E6E-B8AB-E35C82C49367",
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
	return @"SmartyPants";
}

@end
