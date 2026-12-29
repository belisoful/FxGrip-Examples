// Gain: what the Gain sample of DaVinci Resolve does.
//
// Shows a kernel value the effect computes from its parameters, a toggle whose record enables four sliders,
// and an on-screen control that draws. After a change of Gain.slang:
//   Scripts/fxgrip-slang.sh --entry gain Gain.slang
#import <FxGrip/FxGrip.h>

enum { kGainScale = 1, kGainPerChannel = 3, kGainRed, kGainGreen, kGainBlue, kGainAlpha };

static NSString *const kGainControlUUID = @"F6704C58-B4FD-441C-881D-B8FAF7D204D1";

@interface GainPort : FxGripKernelEffect <FxGripRegisteredPlugin>
@end

@implementation GainPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Gain (Resolve Sample)",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Scales the image, and each of its channels",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"9B037743-9A3D-4EBC-8B04-86D3285D7B3E",
		@"version" : @1000,
		@"osc" : @[ kGainControlUUID ],
	};
}

- (NSString *)shaderResourceName
{
	return @"Gain";
}

- (double)scaleOf:(FxParameterId)parameterID atTime:(CMTime)time
{
	return [(FxGripFloatParameter *)self[parameterID] valueAtTime:time];
}

// Scale is for the color. The alpha has only its own slider.
- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)time
{
	const double all = [self scaleOf:kGainScale atTime:time];
	simd_double4 factors = simd_make_double4(all, all, all, 1);
	if ([(FxGripToggleParameter *)self[kGainPerChannel] valueAtTime:time]) {
		factors *= simd_make_double4([self scaleOf:kGainRed atTime:time], [self scaleOf:kGainGreen atTime:time],
									 [self scaleOf:kGainBlue atTime:time], [self scaleOf:kGainAlpha atTime:time]);
	}
	FxGripShaderValues *values = [super shaderValuesAtTime:time];
	[values setComponents:@[ @(factors.x), @(factors.y), @(factors.z), @(factors.w) ] forKey:@"factors"];
	return values;
}

@end

// A line, a circle, and a name at fixed places of the image, in pixels.
@interface GainControlPort : FxGripOnScreenControl <FxGripRegisteredPlugin>
@end

@implementation GainControlPort
{
	FxGripOSCHUDPart *_name;
}

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Gain Drawing",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"The drawing of Gain (Resolve Sample)",
		@"protocolNames" : @[ @"FxOnScreenControl" ],
		@"uuid" : kGainControlUUID,
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		_name = [FxGripOSCHUDPart partWithID:1 text:@"Gain"];
		_name.textColor = simd_make_float4(1, 0.3f, 0.3f, 1);
		_name.backgroundColor = simd_make_float4(0, 0, 0, 0);
		__weak GainControlPort *weakSelf = self;
		_name.objectAnchorBlock = ^CGPoint(CMTime time) {
			return [weakSelf objectPointAtX:200 y:200];
		};
		[self addPart:_name];
	}
	return self;
}

- (CGPoint)objectPointAtX:(double)x y:(double)y
{
	const NSRect input = [self.apiManager.onScreenControlAPIv4 inputBounds];
	return CGPointMake(x / MAX(NSWidth(input), 1), y / MAX(NSHeight(input), 1));
}

- (CGPoint)canvasPointAtX:(double)x y:(double)y
{
	return [self canvasPointFromObjectPoint:[self objectPointAtX:x y:y]];
}

- (void)drawOSC:(FxImageTile *)destinationImage
 commandEncoder:(id<MTLRenderCommandEncoder>)commandEncoder
	 canvasSize:(CGSize)canvasSize
	 activePart:(NSInteger)activePart
		 atTime:(CMTime)time
{
	const simd_float4 red = _name.textColor;
	const CGPoint line[2] = { [self canvasPointAtX:0 y:0], [self canvasPointAtX:100 y:100] };
	[self strokeCanvasPoints:line count:2 closed:NO color:red withShadow:NO canvasSize:canvasSize commandEncoder:commandEncoder];
	CGPoint circle[48];
	for (int i = 0; i < 48; i++) {
		circle[i] = [self canvasPointAtX:150 + 50 * cos(i * M_PI / 24) y:150 + 50 * sin(i * M_PI / 24)];
	}
	[self strokeCanvasPoints:circle count:48 closed:YES color:red withShadow:NO canvasSize:canvasSize commandEncoder:commandEncoder];
	[super drawOSC:destinationImage commandEncoder:commandEncoder canvasSize:canvasSize activePart:activePart atTime:time];
}

@end
