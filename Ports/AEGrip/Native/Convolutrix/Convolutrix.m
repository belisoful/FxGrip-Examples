// Convolutrix: sharpens and blends in a color. The shader reads the neighbors of a pixel, so its metadata asks
// for a margin of one pixel. The group of the color starts closed.
//
// The original also names the files and fonts that a project needs. FxPlug has no such question.
#import <FxGrip/FxGrip.h>

@interface ConvolutrixPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ConvolutrixPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Convolutrix",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Sharpens and blends in a color",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"9C4D4FC5-4FAF-4A55-A37C-A038B527CD74",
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
	return @"Convolutrix";
}

@end
