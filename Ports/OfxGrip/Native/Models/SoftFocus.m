// Soft Focus: a model that changes the source.
//
// Shows FxGripMLImageEffect. It gives the backend the source tile with the margin the model asks for, keeps
// the result for each frame, and writes it. The model here is a box blur by Metal Performance Shaders.
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#import <FxGrip/FxGrip.h>

enum { kSoftFocusRadius = 1 };

@interface SoftFocusPort : FxGripMLImageEffect <FxGripRegisteredPlugin>
@end

@implementation SoftFocusPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Soft Focus",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Softens the picture with an inference backend",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"AB52B289-2F44-4188-854C-6E6CB0C4BB50",
		@"version" : @1000,
	};
}

// Averages each pixel with those around it.
static NSDictionary<NSString *, id> *Soften(FxGripInferenceRequest *request, NSError **error)
{
	FxImageTile *tile = [request inputForKey:@"image"];
	id<MTLTexture> image = [tile metalTextureForDevice:request.device];
	const NSUInteger radius = (NSUInteger)lround([[request parameterForKey:@"radius"] doubleValue] * tile.pixelScale.x);
	MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:image.pixelFormat width:image.width height:image.height mipmapped:NO];
	descriptor.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
	descriptor.storageMode = MTLStorageModeShared;
	id<MTLTexture> output = [image.device newTextureWithDescriptor:descriptor];
	id<MTLCommandQueue> queue = [[FxGripMTLDeviceCache.deviceCache deviceWithRegistryID:image.device.registryID pixelFormat:image.pixelFormat] getNextFreeCommandQueue];
	id<MTLCommandBuffer> commands = [queue commandBuffer];
	if (output != nil && commands != nil) {
		MPSImageBox *box = [[MPSImageBox alloc] initWithDevice:image.device kernelWidth:2 * radius + 1 kernelHeight:2 * radius + 1];
		box.edgeMode = MPSImageEdgeModeClamp;
		[box encodeToCommandBuffer:commands sourceTexture:image destinationTexture:output];
		[commands commit];
		[commands waitUntilCompleted];
	}
	[FxGripMTLDeviceCache returnCommandQueue:queue];
	if (output == nil || commands.status != MTLCommandBufferStatusCompleted) {
		if (error != NULL) {
			*error = commands.error ?: [NSError errorWithDomain:FxGripPlugErrorDomain code:kFxGripError_InferenceBackendFailure userInfo:@{NSLocalizedDescriptionKey : @"The GPU could not soften the image"}];
		}
		return nil;
	}
	return @{@"image" : output};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.desiredProcessingColorInfo = kFxImageColorInfo_RGB_GAMMA_VIDEO;
	}
	return self;
}

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
	NSMutableArray<NSDictionary *> *parameters = [super parametersConfiguration];
	[parameters addObject:@{ @"id" : @(kSoftFocusRadius), @"type" : @"float", @"name" : @"Radius", @"default" : @8, @"minimum" : @0, @"maximum" : @100, @"slidermin" : @0, @"slidermax" : @50, @"delta" : @0.1 }];
	return parameters;
}

- (id<FxGripInferenceBackend>)defaultInferenceBackend
{
	return [FxGripBlockBackend backendWithIdentifier:@"example.soften" block:^NSDictionary<NSString *, id> *(FxGripInferenceRequest *request, NSError **error) {
		return Soften(request, error);
	}];
}

- (NSDictionary<NSString *, id> *)inferenceParametersAtTime:(CMTime)time
{
	return @{ @"radius" : @([(FxGripFloatParameter *)self[kSoftFocusRadius] valueAtTime:time]) };
}

- (double)inputMarginForParameters:(NSDictionary<NSString *, id> *)parameters
{
	return [parameters[@"radius"] doubleValue];
}

// The model reads pixels, so a smaller render needs a smaller radius. A texture does not tell its scale, and
// the tile does.
- (id)imageInputForSourceTile:(FxImageTile *)sourceTile atTime:(CMTime)time error:(NSError **)error
{
	return sourceTile;
}

@end
