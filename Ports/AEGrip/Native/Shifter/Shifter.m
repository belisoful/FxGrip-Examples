// Shifter: moves a copy of the image and blends it with the image. A shader does the picture; the effect asks
// the host for the part of the image that the copy comes from.
//
// The original also takes a message from another plug-in of After Effects. FxPlug has nothing like it.
#import <FxGrip/FxGrip.h>

static const FxParameterId kOffset = 1;

@interface ShifterPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ShifterPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Shifter",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Blends the image with a moved copy of itself",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"F5EADB89-8846-4649-916B-430A1646DB91",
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
	return @"Shifter";
}

- (BOOL)sourceTileRect:(FxRect *)sourceTileRect
	  sourceImageIndex:(NSUInteger)sourceImageIndex
		  sourceImages:(NSArray<FxImageTile *> *)sourceImages
   destinationTileRect:(FxRect)destinationTileRect
	  destinationImage:(FxImageTile *)destinationImage
		   pluginCoder:(NSCoder *)coder
				atTime:(CMTime)renderTime
				 error:(NSError **)error
{
	FxGripPoint offset = {0};
	if (![coder decodePoint:&offset atIndex:kOffset]) {
		return NO;
	}
	const FxRect image = sourceImages[sourceImageIndex].imagePixelBounds;
	const int right = (int)floor((offset.x - 0.5) * FxGripRectWidth(image));
	const int up = (int)floor((offset.y - 0.5) * FxGripRectHeight(image));
	// Reading between pixels takes one more on each side.
	const FxRect moved = FxGripRectInset(FxGripRectOffset(destinationTileRect, -right, -up), -2, -2);
	*sourceTileRect = FxGripRectIntersection(FxGripRectUnion(destinationTileRect, moved), image);
	return YES;
}

@end
