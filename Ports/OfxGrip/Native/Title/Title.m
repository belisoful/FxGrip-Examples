// Title: text over the picture, with a fade that two buttons write and remove.
//
// Shows FxGripTextImage, which styles text from parameters and draws it over a tile, and keyframe presets,
// which spread values over the length of the effect in one undo step.
#import <FxGrip/FxGrip.h>

enum { kTitleText = 1, kTitleCenter = 2, kTitleSize = 3, kTitleColor = 4, kTitleOpacity = 5, kTitleFade = 6, kTitleNoFade = 7 };

@interface TitlePort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation TitlePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Title",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Text over the picture, with a fade",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"A72C7B67-0F17-42F2-A03F-B0B6134556D6",
		@"version" : @1000,
	};
}

- (NSString *)shaderResourceName
{
	return @"Title";
}

- (BOOL)parameterClicked:(FxParameterId)parameterID
{
	if (parameterID == kTitleFade) {
		// The fade takes the first and the last tenth of the clip.
		return [self setKeyframeValues:@[ @0, @1, @1, @0 ] atFractions:@[ @0, @0.1, @0.9, @1 ] ofParameter:kTitleOpacity segmentStyle:kFxKeyframeSegmentStyle_Linear undoName:@"Fade In and Out" error:NULL];
	}
	if (parameterID == kTitleNoFade) {
		return [self removeKeyframesOfParameter:kTitleOpacity error:NULL]
			&& [self.apiManager.paramSetAPIv5 setFloatValue:1 toParameter:kTitleOpacity atTime:kCMTimeZero];
	}
	return [super parameterClicked:parameterID];
}

- (BOOL)renderDestinationImage:(FxImageTile *)destinationImage
				  sourceImages:(NSArray<FxImageTile *> *)sourceImages
				   pluginCoder:(NSCoder *)coder
						atTime:(CMTime)renderTime
						 error:(NSError **)error
{
	if (![super renderDestinationImage:destinationImage sourceImages:sourceImages pluginCoder:coder atTime:renderTime error:error]) {
		return NO;
	}
	FxGripColor color = {0};
	[coder decodeColor:&color atIndex:kTitleColor];
	color.a = [coder decodeDoubleAtIndex:kTitleOpacity];
	NSAttributedString *text = [FxGripTextImage attributedStringWithText:[coder decodeObjectOfClass:NSString.class atIndex:kTitleText]
																fontName:@"Helvetica"
																fontSize:[coder decodeDoubleAtIndex:kTitleSize]
																   color:color
															  tightLines:NO];
	if (text.length == 0) {
		return YES;
	}
	FxGripPoint center = {0};
	[coder decodePoint:&center atIndex:kTitleCenter];
	const CGRect area = [destinationImage fxg_pixelRectForAttributedString:text centeredAtPoint:CGPointMake(center.x, center.y)];
	return [destinationImage fxg_drawAttributedString:text inPixelRect:area colorInfo:self.desiredProcessingColorInfo error:error];
}

@end
