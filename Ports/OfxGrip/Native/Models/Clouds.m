// Clouds: a model that makes an image from two numbers.
//
// Shows FxGripMLImageGenerator. The model makes one size of picture, and the generator fits it to the frame.
#import <FxGrip/FxGrip.h>

enum { kCloudsSeed = 1, kCloudsDetail = 2 };
static const int kCloudsWidth = 256, kCloudsHeight = 144;

@interface CloudsPort : FxGripMLImageGenerator <FxGripRegisteredPlugin>
@end

@implementation CloudsPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Clouds",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Makes clouds with an inference backend",
		@"protocolNames" : @[ @"FxGenerator" ],
		@"uuid" : @"49E41112-B1D2-4248-8FBF-4D39BFAC8D2E",
		@"version" : @1000,
	};
}

// A value from 0 to 1 that depends on a lattice point and a seed alone.
static double Lattice(int x, int y, uint32_t seed)
{
	uint32_t h = seed * 374761393u + (uint32_t)x * 668265263u + (uint32_t)y * 2246822519u;
	h = (h ^ (h >> 13)) * 1274126177u;
	return (h ^ (h >> 16)) / 4294967295.0;
}

static double SmoothNoise(double x, double y, uint32_t seed)
{
	const int ix = (int)floor(x), iy = (int)floor(y);
	const double tx = simd_smoothstep(0.0, 1.0, x - ix), ty = simd_smoothstep(0.0, 1.0, y - iy);
	const double low = simd_mix(Lattice(ix, iy, seed), Lattice(ix + 1, iy, seed), tx);
	const double high = simd_mix(Lattice(ix, iy + 1, seed), Lattice(ix + 1, iy + 1, seed), tx);
	return simd_mix(low, high, ty);
}

static NSDictionary<NSString *, id> *MakeClouds(FxGripInferenceRequest *request, NSError **error)
{
	const uint32_t seed = [[request parameterForKey:@"seed"] unsignedIntValue];
	const double detail = [[request parameterForKey:@"detail"] doubleValue];
	NSMutableData *pixels = [NSMutableData dataWithLength:kCloudsWidth * kCloudsHeight * sizeof(simd_float4)];
	simd_float4 *row = pixels.mutableBytes;
	for (int y = 0; y < kCloudsHeight; y++, row += kCloudsWidth) {
		for (int x = 0; x < kCloudsWidth; x++) {
			double value = 0, weight = 0.5, scale = detail / kCloudsHeight;
			for (uint32_t octave = 0; octave < 4; octave++) {
				value += SmoothNoise(x * scale, y * scale, seed + octave) * weight;
				weight /= 2;
				scale *= 2;
			}
			row[x] = simd_make_float4(value, value, value, 1);
		}
	}
	MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA32Float width:kCloudsWidth height:kCloudsHeight mipmapped:NO];
	descriptor.storageMode = MTLStorageModeShared;
	id<MTLTexture> image = [request.device newTextureWithDescriptor:descriptor];
	if (image == nil) {
		if (error != NULL) {
			*error = [NSError errorWithDomain:FxGripPlugErrorDomain code:kFxGripError_InferenceBackendFailure userInfo:@{NSLocalizedDescriptionKey : @"The GPU has no memory for the clouds"}];
		}
		return nil;
	}
	[image replaceRegion:MTLRegionMake2D(0, 0, kCloudsWidth, kCloudsHeight) mipmapLevel:0 withBytes:pixels.bytes bytesPerRow:kCloudsWidth * sizeof(simd_float4)];
	return @{@"image" : image};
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
	[parameters addObject:@{ @"id" : @(kCloudsSeed), @"type" : @"integer", @"name" : @"Seed", @"default" : @0, @"minimum" : @0, @"maximum" : @100000, @"slidermin" : @0, @"slidermax" : @100 }];
	[parameters addObject:@{ @"id" : @(kCloudsDetail), @"type" : @"float", @"name" : @"Detail", @"default" : @6, @"minimum" : @1, @"maximum" : @64, @"slidermin" : @1, @"slidermax" : @20, @"delta" : @0.1 }];
	return parameters;
}

- (id<FxGripInferenceBackend>)defaultInferenceBackend
{
	return [FxGripBlockBackend backendWithIdentifier:@"example.clouds" block:^NSDictionary<NSString *, id> *(FxGripInferenceRequest *request, NSError **error) {
		return MakeClouds(request, error);
	}];
}

- (NSDictionary<NSString *, id> *)inferenceParametersAtTime:(CMTime)time
{
	return @{
		@"seed" : @([(FxGripIntParameter *)self[kCloudsSeed] valueAtTime:time]),
		@"detail" : @([(FxGripFloatParameter *)self[kCloudsDetail] valueAtTime:time]),
	};
}

- (BOOL)fitsOutput
{
	return YES;
}

@end
