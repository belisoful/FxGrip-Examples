// Snow: flakes that fall between the camera and the source.
//
// Shows FxGripSceneKitEffect: the source as a plane in the host's 3D scene, a particle system in front of
// it, and the host's camera and lights. FxGrip's particle system repeats: a frame rendered twice, in any
// order, has the same flakes in the same places.
#import <FxGrip/FxGrip.h>
#import <SceneKit/SceneKit.h>

enum { kSnowFlakes = 1, kSnowSize = 2, kSnowSpeed = 3, kSnowSeed = 4 };

static const NSTimeInterval kSnowLife = 4;

@interface SnowPort : FxGripSceneKitEffect <FxGripRegisteredPlugin>
@end

@implementation SnowPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Snow",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Lets snow fall in front of the source",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"0B8DFF1D-2DA1-4B46-AB49-3F5D39A15CEF",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.drawsInScreenSpace = YES;
		self.mayRemapTime = NO;
		// The snow moves while every parameter stands still.
		self.variesWhenParamsAreStatic = YES;
		// The snow already falls at the first frame.
		self.simulationStartsAtInput = YES;
		self.simulationPreroll = kSnowLife;
	}
	return self;
}

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
	NSMutableArray<NSDictionary *> *parameters = [super parametersConfiguration];
	[parameters addObjectsFromArray:@[
		@{ @"id" : @(kSnowFlakes), @"type" : @"float", @"name" : @"Flakes per Second", @"default" : @60, @"minimum" : @0, @"maximum" : @2000, @"slidermin" : @0, @"slidermax" : @400, @"delta" : @1 },
		@{ @"id" : @(kSnowSize), @"type" : @"float", @"name" : @"Size", @"default" : @0.02, @"minimum" : @0, @"maximum" : @1, @"slidermin" : @0, @"slidermax" : @0.1, @"delta" : @0.001, @"description" : @"The size of a flake as a part of the picture's height" },
		@{ @"id" : @(kSnowSpeed), @"type" : @"float", @"name" : @"Speed", @"default" : @0.4, @"minimum" : @0, @"maximum" : @10, @"slidermin" : @0, @"slidermax" : @2, @"delta" : @0.01 },
		@{ @"id" : @(kSnowSeed), @"type" : @"integer", @"name" : @"Seed", @"default" : @0, @"minimum" : @0, @"maximum" : @100000, @"slidermin" : @0, @"slidermax" : @100 },
	]];
	return parameters;
}

- (id<FxGripSceneKitBackend>)defaultSpaceBackend
{
	return [[FxGripSceneKitPhysicsBackend alloc] init];
}

- (void)updateLayerContents:(SCNNode *)layerNode inScene:(SCNScene *)scene size:(CGSize)picture fromCoder:(NSCoder *)coder atTime:(CMTime)renderTime
{
	const double flakes = [coder decodeDoubleAtIndex:kSnowFlakes];
	const double size = [coder decodeDoubleAtIndex:kSnowSize];
	const double speed = [coder decodeDoubleAtIndex:kSnowSpeed];
	if (flakes <= 0 || size <= 0) {
		return;
	}
	const double height = picture.height;
	FxGripParticleSystem *snow = [FxGripParticleSystem new];
	snow.seed = (uint32_t)[coder decodeIntAtIndex:kSnowSeed];
	snow.birthRate = flakes;
	snow.loops = YES;
	snow.particleLifeSpan = kSnowLife;
	snow.particleVelocity = speed * height;
	snow.particleVelocityVariation = 0.2 * speed * height;
	snow.emittingDirection = SCNVector3Make(0, -1, 0);
	snow.emitterShape = [SCNBox boxWithWidth:2.4 * height height:0 length:0.8 * height chamferRadius:0];
	snow.birthDirection = SCNParticleBirthDirectionConstant;
	// SceneKit's size of a particle is from its center to its edge.
	snow.particleSize = 0.5 * size * height;
	snow.particleSizeVariation = 0.25 * size * height;
	snow.particleImage = FxGripParticleSystem.softParticleImage;
	snow.lightingEnabled = NO;
	snow.sortingMode = SCNParticleSortingModeDistance;

	SCNNode *sky = [SCNNode node];
	sky.position = SCNVector3Make(0, 0.7 * height, 0.5 * height);
	[sky addParticleSystem:snow];
	[layerNode addChildNode:sky];
}

@end
