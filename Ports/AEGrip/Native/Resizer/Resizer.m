// Resizer: adds a border around the image.
//
// Shows an output that is larger than the image, a parameter that starts off in projects saved before it came, and
// the lights of the scene. Only Motion has lights, and there the border takes the color of the first one once the
// user turns that on.
#import <FxGrip/FxGrip.h>

enum : FxParameterId {
	kBorder = 1,
	kBorderColor,
	kScales,
	kLit,
};

// The version that brought "Scale with Resolution".
static const unsigned int kVersionWithScale = 1001;

@interface ResizerPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ResizerPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Resizer",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Adds a border around the image",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"0E2B8616-C2AA-4AD4-B7F6-D1D5CE21953E",
		@"version" : @1001,
	};
}

- (NSString *)shaderResourceName
{
	return @"Resizer";
}

- (BOOL)upgradeFromVersion:(unsigned int)fromVersion currentVersion:(unsigned int)currentVersion error:(NSError **)error
{
	if (fromVersion < kVersionWithScale) {
		return [self.apiManager.paramSetAPIv5 setBoolValue:NO toParameter:kScales atTime:kCMTimeZero];
	}
	return YES;
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
	FxGripShaderValues *values = [super shaderValuesAtTime:renderTime];
	id<FxParameterRetrievalAPI_v6> get = self.apiManager.paramGetAPIv6;
	double red = 0;
	double green = 0;
	double blue = 0;
	BOOL lit = NO;
	[get getRedValue:&red greenValue:&green blueValue:&blue fromParameter:kBorderColor atTime:renderTime];
	[get getBoolValue:&lit fromParameter:kLit atTime:renderTime];
	id<FxLightingAPI_v3> lights = lit ? self.apiManager.lightingAPIv3 : nil;
	FxLight light = {0};
	if ([lights numberOfLightsAtTime:renderTime] > 0 && [lights lightInfo:&light forLight:0 atTime:renderTime error:NULL]) {
		NSColor *color = [light.color colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
		if (color != nil) {
			red = color.redComponent;
			green = color.greenComponent;
			blue = color.blueComponent;
		}
	}
	[values setComponents:@[ @(red), @(green), @(blue) ] forKey:@"border"];
	return values;
}

// The border is cut to whole pixels, and without "Scale with Resolution" it counts pixels of any size. A shader's
// `grow` rounds up and always scales.
- (BOOL)destinationImageRect:(FxRect *)destinationImageRect
				sourceImages:(NSArray<FxImageTile *> *)sourceImages
			destinationImage:(FxImageTile *)destinationImage
				 pluginCoder:(NSCoder *)coder
					  atTime:(CMTime)renderTime
					   error:(NSError **)error
{
	const int border = [coder decodeIntAtIndex:kBorder];
	const simd_float2 scale = [coder decodeBoolAtIndex:kScales] ? sourceImages[0].pixelScale : simd_make_float2(1, 1);
	*destinationImageRect = FxGripRectInset(sourceImages[0].imagePixelBounds, -(int)(border * scale.x), -(int)(border * scale.y));
	return YES;
}

@end
