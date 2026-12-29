// A PortsHost with what the OfxGrip ports also need of a host: an image well can be empty, the clip ends,
// an analysis runs over the whole clip as soon as it starts, an effect gets only the part of an image it asked for, and an on-screen control has a canvas.
#import <AVFoundation/AVFoundation.h>
#import "PortsHost.h"

NS_ASSUME_NONNULL_BEGIN

@interface OfxPortsHost : PortsHost

// Asked for an image parameter, a nil from `sourceForRequest` is an empty well here, and gives a tile
// without a surface. So does a clip request outside the clip.

// Draws the control on a canvas of `frame` times `zoom`, with (0, 0) at its lower left.
- (nullable FxGripTilePixels *)drawControl:(FxGripOnScreenControl *)control atTime:(CMTime)time;
// Presses at `from`, drags to `to`, and releases, in canvas pixels.
- (void)drag:(FxGripOnScreenControl *)control from:(CGPoint)from to:(CGPoint)to;
@property double zoom;                  // 1 at first

@property (readonly, copy, nullable) NSString *pluginUUID;

// Whether the host answers for a 3D scene: the picture's center at the origin, and a camera in front of it,
// one picture height and a half away, that shows just the picture.
@property BOOL hasSpace;

// The version of the plug-in that made the project. 0 is a host without the versioning API.
@property unsigned int projectVersion;

// The entries a menu was created with.
- (nullable NSArray<NSString *> *)menuOf:(UInt32)parameterID;

// The times of a parameter's keyframes, which the effect makes and removes through FxKeyframeAPI_v3. The
// value between two of them is on a line.
- (NSArray<NSValue *> *)keyTimesOf:(UInt32)parameterID;
- (nullable id)keyedValueOf:(UInt32)parameterID atTime:(CMTime)time;

@end

// Makes every pixel of the clip one color.
PortsPixels OfxFlat(float red, float green, float blue, float alpha);

#define OfxAssertPixel(pixel, red, green, blue, alpha, accuracy) \
	do { \
		const simd_float4 ofxPixel = (pixel); \
		XCTAssertEqualWithAccuracy(ofxPixel.x, (red), (accuracy), @"red"); \
		XCTAssertEqualWithAccuracy(ofxPixel.y, (green), (accuracy), @"green"); \
		XCTAssertEqualWithAccuracy(ofxPixel.z, (blue), (accuracy), @"blue"); \
		XCTAssertEqualWithAccuracy(ofxPixel.w, (alpha), (accuracy), @"alpha"); \
	} while (0)

NS_ASSUME_NONNULL_END
