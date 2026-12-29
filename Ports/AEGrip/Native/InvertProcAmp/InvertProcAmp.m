// Invert ProcAmp: inverts the colors and changes their brightness, contrast, hue, and saturation. One Slang
// kernel does the work. Its comment block declares the parameters.
#import <FxGrip/FxGrip.h>

@interface InvertProcAmpPort : FxGripKernelEffect <FxGripRegisteredPlugin>
@end

@implementation InvertProcAmpPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Invert ProcAmp",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Inverts the colors and changes their brightness, contrast, hue, and saturation",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"5365F70C-E4C6-4F15-95A1-2CDBBBB4A8A4",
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
	return @"InvertProcAmp";
}

@end
