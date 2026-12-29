// Temporal Blur: what the temporal blur sample of DaVinci Resolve does. Blends a frame with one before it
// and one after it.
//
// Shows frames at other times. TemporalBlur.slang declares the two frames, and FxGrip asks the host for
// them. After a change:
//   Scripts/fxgrip-slang.sh --entry blendFrames TemporalBlur.slang
#import <FxGrip/FxGrip.h>

@interface TemporalBlurPort : FxGripKernelEffect <FxGripRegisteredPlugin>
@end

@implementation TemporalBlurPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Temporal Blur (Resolve Sample)",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Blends each frame with an earlier and a later one",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"ECD74546-40AC-4DEA-A6AB-E292DDFCF9E4",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"TemporalBlur";
}

@end
