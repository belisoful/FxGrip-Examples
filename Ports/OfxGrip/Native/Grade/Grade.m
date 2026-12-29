// Grade: levels and curves with presets.
//
// Shows what FxGrip has for a look:
// - Curves in the inspector, one parameter with an editor for each channel.
// - The host's own histogram for the levels.
// - The presets menu. It lists the presets of the registration record and the user's own, and saves new
//   ones. Browse Presets shows them with their pictures.
//
// After a change of Grade.slang:
//   Scripts/fxgrip-slang.sh --entry grade Grade.slang
#import <FxGrip/FxGrip.h>

enum { kGradePresets = 1, kGradeCurves = 3, kGradeTableWidth = 1024 };

// The rows of the kernel's table, from the first. The parameter has the same channels.
static NSArray<NSString *> *GradeChannels(void)
{
	return @[ @"luma", @"red", @"green", @"blue" ];
}

@interface GradePort : FxGripKernelEffect <FxGripRegisteredPlugin, FxCustomParameterViewHost_v2>
@end

@implementation GradePort

#pragma mark - Presets

// A look is a whole set of curves, so it replaces the one before it.
static NSDictionary *Look(NSString *name, NSString *category, NSDictionary<NSString *, NSArray *> *curves)
{
	return @{
		kFxParameterProperty_TargetPresetValues : @{ @(kGradeCurves).stringValue : curves },
		kFxParameterProperty_TargetPresetReplaces : @YES,
		kFxPresetProperty_Category : category,
		kFxPresetProperty_Thumbnail : [name stringByAppendingPathExtension:@"png"],
	};
}

static NSDictionary *Looks(void)
{
	return @{
		// Lifts the dark parts and lowers the bright ones.
		@"Faded" : Look(@"Faded", @"Tone", @{ @"luma" : @[ @[ @0, @0.2 ], @[ @1, @0.8 ] ] }),
		@"Contrast" : Look(@"Contrast", @"Tone", @{ @"luma" : @[ @[ @0, @0 ], @[ @0.25, @0.15 ], @[ @0.75, @0.85 ], @[ @1, @1 ] ] }),
		@"Warm" : Look(@"Warm", @"Color", @{ @"red" : @[ @[ @0, @0.1 ], @[ @1, @1 ] ], @"blue" : @[ @[ @0, @0 ], @[ @1, @0.8 ] ] }),
	};
}

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Grade",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Levels and curves with presets",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"DEDCEEF1-21E7-455F-9928-0C0AA03C7B2B",
		@"version" : @1000,
		kProPlugPlugInX_PresetsProperty : @{ @"look" : Looks() },
	};
}

- (NSMutableArray<id<FxGripExtension>> *)loadExtensions
{
	// The preset browser opens in it.
	NSMutableArray<id<FxGripExtension>> *extensions = [super loadExtensions];
	[extensions addObject:(id<FxGripExtension>)[self newWindowExtension]];
	return extensions;
}

- (NSURL *)kernelURL
{
	return [[NSBundle bundleForClass:self.class] URLForResource:@"Grade" withExtension:@"slang"];
}

- (NSMutableArray<NSDictionary *> *)parametersConfiguration
{
	NSMutableArray<NSDictionary *> *parameters = [super parametersConfiguration];
	// The kernel declares the levels.
	[parameters insertObject:
		@{ @"id" : @(kGradePresets), @"type" : kFxParameterType_Presets, @"name" : @"Presets", @"tags" : @[ @"look" ], kFxParameterProperty_PresetBrowser : @YES }
		atIndex:0];
	[parameters addObject:@{ @"id" : @(kGradeCurves), @"type" : kFxParameterType_Curves, @"name" : @"Curves", @"tags" : @[ @"look" ] }];
	return parameters;
}

#pragma mark - Render

- (BOOL)prepareShaderValues:(FxGripShaderValues *)values
		   destinationImage:(FxImageTile *)destinationImage
			   sourceImages:(NSArray<FxImageTile *> *)sourceImages
				pluginCoder:(NSCoder *)coder
					 atTime:(CMTime)renderTime
					  error:(NSError **)error
{
	FxGripCurveSetData *set = [coder decodeObjectOfClass:FxGripCurveSetData.class atIndex:kGradeCurves];
	FxGripCurveData *line = [FxGripCurveData identityCurveWithRole:FxGripCurveRoleRemap domain:FxGripCurveDomainLinear];
	const NSUInteger rows = GradeChannels().count;
	// Not every GPU filters 32-bit floats.
	MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatR16Float width:kGradeTableWidth height:rows mipmapped:NO];
	id<MTLTexture> curves = [destinationImage.device newTextureWithDescriptor:descriptor];
	for (NSUInteger row = 0; row < rows; row++) {
		float table[kGradeTableWidth];
		__fp16 halves[kGradeTableWidth];
		[[set curveForKey:GradeChannels()[row]] ?: line buildLUT:table count:kGradeTableWidth];
		for (NSUInteger i = 0; i < kGradeTableWidth; i++) {
			halves[i] = (__fp16)table[i];
		}
		[curves replaceRegion:MTLRegionMake2D(0, row, kGradeTableWidth, 1) mipmapLevel:0 withBytes:halves bytesPerRow:sizeof(halves)];
	}
	[values setTexture:curves forKey:@"curves"];
	return YES;
}

@end
