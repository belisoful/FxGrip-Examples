// The test host, with what the direct ports need besides: source tiles cut to what the effect asks for,
// images of other sizes, dynamic parameters, paths, lights, and actions outside of a render.
#import "PortsHost.h"

NS_ASSUME_NONNULL_BEGIN

@interface NativeHost : PortsHost <FxDynamicParameterAPI_v3, FxCustomParameterActionAPI_v4>

// FxGrip finds an effect's registration in the bundle's Info.plist, and a test bundle has none. This gives the
// effect the one its class states, which turns on the data FxGrip keeps with the project.
+ (instancetype)hostWithRegisteredEffect:(Class)effectClass;
// The same in a project that holds these values.
+ (instancetype)hostWithRegisteredEffect:(Class)effectClass saved:(NSDictionary<NSNumber *, id> *)values;

// The full-size bounds of an image that is not as large as the frame. An empty rectangle is an image well
// that holds nothing.
@property (copy, nullable) FxRect (^boundsForRequest)(FxImageTileRequest *request);
// The parts of the images the last render asked for, in the order of the requests.
@property (readonly) NSArray<NSValue *> *sourceTiles;
@property (readonly) FxRect output;    // the last render's whole output
@property CMTime now;                  // where the playhead stands, 0 at first

- (nullable NSArray<NSString *> *)menuOf:(UInt32)parameterID;
// Clicks a button or a help button.
- (void)click:(UInt32)parameterID;

@end

// A closed path with the vertices of a polygon.
@interface NativePath : NSObject <FxPathAPI_v3>
+ (instancetype)pathWithVertices:(NSArray<NSValue *> *)vertices;
// The object a path parameter holds.
@property (readonly) id identifier;
@property (copy) NSArray<NSValue *> *(^verticesAtTime)(CMTime time);
@property BOOL open;
@end

@interface NativeLight : NSObject <FxLightingAPI_v3>
@property simd_float3 color;
@property NSUInteger count;
@end

// A canvas on which the image is `zoom` times as large as its full size, with its lower left corner at `origin`.
@interface NativeCanvas : NSObject <FxOnScreenControlAPI_v4>
@property CGSize image;
@property double zoom;
@property CGPoint origin;
@end

void NativeAssertPixel(simd_float4 pixel, simd_float4 expected, float accuracy, NSString *what);
FxRect NativeRect(int left, int bottom, int right, int top);

NS_ASSUME_NONNULL_END
