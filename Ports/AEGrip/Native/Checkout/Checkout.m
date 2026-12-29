// Checkout: the upper half of the frame shows an image of the user's choice at another time.
//
// FxPlug cannot preset an image well to the effect's own image, and it tells only with the images whether the well
// is empty. So the shader's metadata asks for the effect's own image at the other time too, and an empty well
// shows that one.
//
// The inspector has no options button of its own and FxPlug has no message box. A button and a status line stand in.
#import <BEFoundation/BEFoundation.h>
#import <FxGrip/FxGrip.h>

static const FxParameterId kAbout = 4;

@interface CheckoutPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation CheckoutPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Checkout",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Shows an image at another time in the upper half",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"2A312236-3DCD-4186-9C90-C38ECAAFB411",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Checkout";
}

- (void)clickMore
{
	[(FxGripStatusParameter *)self[kAbout] setText:@"An effect can open a window of its own here." state:BEDotStateOk];
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
	FxGripShaderValues *values = [super shaderValuesAtTime:renderTime];
	// The upper left, which the placement in the metadata names twice: for the frame and for the image.
	[values setComponents:@[ @0, @1 ] forKey:@"corner"];
	return values;
}

@end
