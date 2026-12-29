// A host for the tests: it keeps parameter values, answers the timing calls, and runs an effect's
// render calls in the order Motion does.
#import <FxGrip/FxGrip.h>
#import <XCTest/XCTest.h>
#import "FxPlugStub.h"

NS_ASSUME_NONNULL_BEGIN

typedef simd_float4 (^PortsPixels)(NSInteger x, NSInteger y);

@interface PortsHost : NSObject <PROAPIAccessing>

// Makes the effect and its parameters. The first form is a filter on a clip of the frame's size.
+ (instancetype)hostWithEffect:(Class)effectClass;

@property (readonly) FxGripTileableEffect *effect;
// Names the classes of a custom value that is read. The effect at first; a test of a control sets the control.
@property (weak, nullable) id reader;
@property (readonly) NSMutableArray<NSNumber *> *parameterIDs;   // in the order they were made
@property FxRect frame;                 // full size, in pixels. (0, 0) to (64, 48) at first
@property double scale;                 // 0.5 gives the effect images of half the size
@property CMTime frameDuration;         // 1/30 s at first
@property CMTime duration;              // 10 s at first
@property OSType pixelFormat;           // 32-bit float RGBA at first
@property (copy) PortsPixels source;    // the clip, in full-size pixels
// Other images: the pixels for a request. Nil gives `source`.
@property (copy, nullable) PortsPixels _Nullable (^sourceForRequest)(FxImageTileRequest *request);
@property (readonly) NSArray<FxImageTileRequest *> *requests;    // of the last render
@property (readonly) FxRect sourceTile;                          // asked for the first image in the last render

// A parameter's kind ("float", "int", "bool", "color", "point", "string", "custom", "image", ...), name,
// flags, and value. A color or point is an array of numbers.
- (NSString *)kindOf:(UInt32)parameterID;
- (NSString *)nameOf:(UInt32)parameterID;
- (FxParameterFlags)flagsOf:(UInt32)parameterID;
- (nullable id)valueOf:(UInt32)parameterID;
- (void)setValue:(id)value of:(UInt32)parameterID;
- (void)animate:(UInt32)parameterID with:(id (^)(CMTime time))value;
// Sets the value as the user does: the effect hears of it.
- (void)changeValue:(id)value of:(UInt32)parameterID;

// An object for a protocol the host does not have, such as FxPathAPI_v3.
- (void)setAPI:(id)api forProtocol:(Protocol *)protocol;

// Runs the plug-in state, input, bounds and render calls. Records a test failure and returns nil when one fails.
- (nullable FxGripTilePixels *)renderAtTime:(CMTime)time;
- (nullable FxGripTilePixels *)renderFrame:(NSInteger)frame;
// Renders only a part of the output, as a host does with tiles.
- (nullable FxGripTilePixels *)renderAtTime:(CMTime)time tile:(FxRect)tile;

@end

NS_ASSUME_NONNULL_END
