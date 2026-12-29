// Circle UI: fills an ellipse with green, and the user drags the ellipse on the canvas.
//
// The on-screen control is a plug-in of its own, which the effect names. FxGrip has the handles. Its ellipse is a
// filled one that moves from anywhere inside, so the bare outline is a part of our own.
#import <FxGrip/FxGrip.h>

enum : FxParameterId {
	kRadiusX = 1,
	kRadiusY,
	kCenter,
};

@interface CircleUIPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation CircleUIPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Circle UI",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Fills an ellipse that the user drags on the canvas",
		@"osc" : @"DD57FE65-B90E-4B35-9C54-F03E64376D78",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"E408304B-B09F-45D5-AF88-5B0D144C6F2A",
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
	return @"CircleUI";
}

@end

#pragma mark - On-screen control

@interface CircleUIOutline : FxGripOSCPart
@end

@implementation CircleUIOutline

- (void)drawSelected:(BOOL)selected
		  canvasSize:(CGSize)canvasSize
	  commandEncoder:(id<MTLRenderCommandEncoder>)commandEncoder
			  atTime:(CMTime)time
{
	CGPoint center = CGPointZero;
	double x = 0;
	double y = 0;
	const CGSize input = [self.control.apiManager.onScreenControlAPIv4 inputBounds].size;
	if (input.width <= 0 || input.height <= 0 || ![self.control getObjectPoint:&center fromParameter:kCenter atTime:time]
		|| ![self.control getFloatValue:&x fromParameter:kRadiusX atTime:time] || ![self.control getFloatValue:&y fromParameter:kRadiusY atTime:time]) {
		return;
	}
	CGPoint outline[64];
	for (int i = 0; i < 64; i++) {
		const double angle = i * 2 * M_PI / 64;
		outline[i] = [self.control canvasPointFromObjectPoint:CGPointMake(center.x + x * cos(angle) / input.width, center.y + y * sin(angle) / input.height)];
	}
	[self.control strokeCanvasPoints:outline count:64 closed:YES color:kFxGripOSCOutlineColor withShadow:YES canvasSize:canvasSize commandEncoder:commandEncoder];
}

@end

@interface CircleUIControlPort : FxGripOnScreenControl <FxGripRegisteredPlugin>
@end

@implementation CircleUIControlPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Circle UI Control",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"The canvas control of Circle UI",
		@"protocolNames" : @[ @"FxOnScreenControl" ],
		@"uuid" : @"DD57FE65-B90E-4B35-9C54-F03E64376D78",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		FxGripOSCCircleRadiusHandlePart *right = [FxGripOSCCircleRadiusHandlePart partWithID:3 centerParameterID:kCenter radiusParameterID:kRadiusX];
		FxGripOSCCircleRadiusHandlePart *top = [FxGripOSCCircleRadiusHandlePart partWithID:4 centerParameterID:kCenter radiusParameterID:kRadiusY];
		top.rimAngle = M_PI_2;
		for (FxGripOSCCircleRadiusHandlePart *handle in @[ right, top ]) {
			handle.measuresAlongRimAngle = YES;
			handle.hitRadius = 8;
		}
		[self addParts:@[
			[[CircleUIOutline alloc] initWithPartID:1],
			[FxGripOSCPointHandlePart partWithID:2 parameterID:kCenter],
			right,
			top,
		]];
	}
	return self;
}

@end
