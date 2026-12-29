// Portable: moves the colors toward their average and says which application runs it. FxPlug has no message box, so
// the answer goes to a status line below the button.
//
// An effect should ask for the ability it needs, such as an API that `apiManager` returns, because the name of a
// host says little about what it can do.
#import <BEFoundation/BEFoundation.h>
#import <FxGrip/FxGrip.h>

static const FxParameterId kApplication = 3;

@interface PortablePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation PortablePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Portable",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Moves the colors toward their average and names its host",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"B977A1B0-C534-4660-8333-048E7F0182A9",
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
	return @"Portable";
}

- (void)clickWhichApplication
{
	NSString *host = self.isProjectMotion ? @"Motion" : self.isProjectFinalCutPro ? @"Final Cut Pro" : FxGripConnectedHostBundleIdentifier() ?: @"an unknown application";
	[(FxGripStatusParameter *)self[kApplication] setText:[NSString stringWithFormat:@"This is %@.", host] state:BEDotStateOk];
}

@end
