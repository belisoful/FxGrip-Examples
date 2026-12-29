// Gamma Table: corrects the gamma. The original keeps a table of 256 values in each applied effect and changes
// it in the render. The shader works the power out for each pixel instead, which is exact at every depth.
#import <FxGrip/FxGrip.h>

@interface GammaTablePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation GammaTablePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Gamma Table",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Corrects the gamma",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"316894D4-3E9B-42E9-9D45-2D3BCF7DE43E",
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
	return @"GammaTable";
}

@end
