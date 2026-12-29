// Bounce: a square that falls and bounces in front of the source.
//
// Shows FxGripPhysicsBake. A step of a simulation needs every step before it, and a host renders frames in
// any order. SceneKit simulates the fall, FxGrip keeps every step it has simulated, and Keep Simulation
// saves them in the project.
#import <FxGrip/FxGrip.h>
#import <SceneKit/SceneKit.h>

enum { kBounceGravity = 1, kBounceBounce = 2, kBounceColor = 3, kBounceKeep = 4 };

// In heights of the picture, from its center.
static const double kBounceFloor = -0.4, kBounceSide = 0.2, kBounceStart = 0.5;

@interface BouncePort : FxGripSceneKitEffect <FxGripRegisteredPlugin>
@end

@implementation BouncePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Bounce",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"A square falls and bounces in front of the source",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"24507960-011E-4883-93B2-08ECF46C571D",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.drawsInScreenSpace = YES;
		self.mayRemapTime = NO;
		self.variesWhenParamsAreStatic = YES;
		self.physicsBakeEnabled = YES;
		self.simulationStartsAtInput = YES;
	}
	return self;
}

// One simulation serves every frame, so its settings have one value for the whole clip.
- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
	NSMutableArray<NSDictionary *> *parameters = [super parametersConfiguration];
	[parameters addObjectsFromArray:@[
		@{ @"id" : @(kBounceGravity), @"type" : @"float", @"name" : @"Gravity", @"default" : @2, @"minimum" : @0, @"maximum" : @100, @"slidermin" : @0, @"slidermax" : @10, @"delta" : @0.1, @"flags" : @[ @"notanimatable" ] },
		@{ @"id" : @(kBounceBounce), @"type" : @"float", @"name" : @"Bounce", @"default" : @0.8, @"minimum" : @0, @"maximum" : @1, @"slidermin" : @0, @"slidermax" : @1, @"delta" : @0.01, @"flags" : @[ @"notanimatable" ] },
		@{ @"id" : @(kBounceColor), @"type" : @"rgb", @"name" : @"Color", @"default" : @{ @"red" : @1, @"green" : @0.5, @"blue" : @0 } },
		@{ @"id" : @(kBounceKeep), @"type" : @"button", @"name" : @"Keep Simulation", @"description" : @"Saves the simulated frames in the project" },
	]];
	return parameters;
}

- (BOOL)parameterClicked:(FxParameterId)parameterID
{
	if (parameterID != kBounceKeep) {
		return [super parameterClicked:parameterID];
	}
	return [self savePhysicsBake];
}

// The exact values name the simulation, so a step of another one never shows.
- (NSString *)simulationSignatureFromCoder:(NSCoder *)coder layerSize:(CGSize)picture
{
	return [NSString stringWithFormat:@"%a %a %a", [coder decodeDoubleAtIndex:kBounceGravity], [coder decodeDoubleAtIndex:kBounceBounce], picture.height];
}

- (void)updateLayerContents:(SCNNode *)layerNode inScene:(SCNScene *)scene size:(CGSize)picture fromCoder:(NSCoder *)coder atTime:(CMTime)renderTime
{
	const double height = picture.height;
	const double gravity = [coder decodeDoubleAtIndex:kBounceGravity], bounce = [coder decodeDoubleAtIndex:kBounceBounce];
	// The square falls in front of the picture.
	SCNNode *stage = [SCNNode node];
	stage.position = SCNVector3Make(0, 0, 0.1 * height);
	[layerNode addChildNode:stage];

	FxGripColor color = {0};
	[coder decodeColor:&color atIndex:kBounceColor];
	const CGFloat components[] = {color.r, color.g, color.b, 1};
	const double side = kBounceSide * height;
	SCNPlane *shape = [SCNPlane planeWithWidth:side height:side];
	shape.firstMaterial.lightingModelName = SCNLightingModelConstant;
	// The frame is linear, and SceneKit converts any other color to that.
	CGColorSpaceRef linear = CGColorSpaceCreateWithName(kCGColorSpaceExtendedLinearSRGB);
	shape.firstMaterial.diffuse.contents = CFBridgingRelease(CGColorCreate(linear, components));
	CGColorSpaceRelease(linear);

	SCNNode *square = [SCNNode nodeWithGeometry:shape];
	square.name = @"square";
	square.position = SCNVector3Make(0, kBounceStart * height, 0);
	SCNPhysicsBody *body = [SCNPhysicsBody dynamicBody];
	body.physicsShape = [SCNPhysicsShape shapeWithGeometry:[SCNBox boxWithWidth:side height:side length:side chamferRadius:0] options:nil];
	body.restitution = bounce;
	body.friction = 0;
	body.damping = 0;
	body.angularDamping = 0;
	body.velocityFactor = SCNVector3Make(0, 1, 0);
	body.angularVelocityFactor = SCNVector3Zero;
	body.allowsResting = NO;
	square.physicsBody = body;
	[stage addChildNode:square];

	SCNNode *floor = [SCNNode node];
	floor.position = SCNVector3Make(0, (kBounceFloor - 0.5) * height, 0);
	floor.physicsBody = [SCNPhysicsBody bodyWithType:SCNPhysicsBodyTypeStatic shape:[SCNPhysicsShape shapeWithGeometry:[SCNBox boxWithWidth:height height:height length:height chamferRadius:0] options:nil]];
	floor.physicsBody.restitution = 1;
	floor.physicsBody.friction = 0;
	[stage addChildNode:floor];

	scene.physicsWorld.gravity = [layerNode convertVector:SCNVector3Make(0, -gravity * height, 0) toNode:nil];
}

@end
