#import "NativeHost.h"

@interface PathMasterTests : XCTestCase
@end

@implementation PathMasterTests

- (NativeHost *)hostWithPath:(NativePath *)path
{
	NativeHost *host = [NativeHost hostWithEffect:NSClassFromString(@"PathMasterPort")];
	if (path != nil) {
		[host setAPI:path forProtocol:@protocol(FxPathAPI_v3)];
		[host setValue:path.identifier of:1];
	}
	host.source = ^simd_float4(NSInteger x, NSInteger y) {
		return x % 2 == 0 ? simd_make_float4(0, 0, 0, 0) : simd_make_float4(0.1f, 0.2f, 0.3f, 0.5f);
	};
	return host;
}

- (NativePath *)square
{
	return [NativePath pathWithVertices:@[ @(NSMakePoint(16, 12)), @(NSMakePoint(48, 12)), @(NSMakePoint(48, 36)), @(NSMakePoint(16, 36)) ]];
}

static simd_float4 Filled(simd_float4 under, simd_float3 color, float cover)
{
	const simd_float3 straight = under.w > 0 ? under.xyz / under.w : simd_make_float3(0, 0, 0);
	const float alpha = under.w + cover * (1 - under.w);
	const simd_float3 over = alpha > 0 ? (straight * under.w + color * cover * (1 - under.w)) / alpha : simd_make_float3(0, 0, 0);
	return simd_make_float4((over + color) / 2 * alpha, alpha);
}

- (void)testASharpSquare
{
	NativeHost *host = [self hostWithPath:[self square]];
	[host setValue:@0 of:3];
	[host setValue:@0 of:4];
	[host setValue:@0.6 of:6];
	const simd_float3 red = simd_make_float3(1, 0, 0);
	const simd_float4 clear = simd_make_float4(0, 0, 0, 0);
	const simd_float4 half = simd_make_float4(0.1f, 0.2f, 0.3f, 0.5f);
	FxGripTilePixels *pixels = [host renderFrame:0];
	// With no feather a pixel's middle, half a pixel from the outline, is all in or all out.
	NativeAssertPixel([pixels pixelAtX:16 y:12], Filled(clear, red, 0.6f), 1e-6, @"inside");
	NativeAssertPixel([pixels pixelAtX:47 y:35], Filled(half, red, 0.6f), 1e-6, @"inside");
	NativeAssertPixel([pixels pixelAtX:48 y:35], clear, 1e-6, @"outside");
	NativeAssertPixel([pixels pixelAtX:15 y:35], Filled(half, red, 0), 1e-6, @"outside");
	[host setValue:@YES of:5];
	pixels = [host renderFrame:0];
	NativeAssertPixel([pixels pixelAtX:16 y:12], clear, 1e-6, @"inverted");
	NativeAssertPixel([pixels pixelAtX:50 y:35], Filled(clear, red, 0.6f), 1e-6, @"inverted");
}

- (void)testTheFeatherGrowsAcrossTheOutlineAtEachSize
{
	NativeHost *host = [self hostWithPath:[self square]];
	[host setValue:@20 of:3];
	[host setValue:@0 of:4];
	host.source = ^simd_float4(NSInteger x, NSInteger y) { return simd_make_float4(0, 0, 0, 0); };
	FxGripTilePixels *pixels = [host renderFrame:0];
	for (int x = 8; x < 24; x++) {
		const float cover = simd_clamp(0.5 + (x + 0.5 - 16) / 20, 0.0, 1.0);
		XCTAssertEqualWithAccuracy([pixels pixelAtX:x y:24].w, cover, 1e-5, @"%d", x);
	}
	host.scale = 0.5;
	pixels = [host renderAtTime:kCMTimeZero tile:NativeRect(4, 8, 12, 16)];
	for (int x = 4; x < 12; x++) {
		const float cover = simd_clamp(0.5 + (x + 0.5 - 8) / 10, 0.0, 1.0);
		XCTAssertEqualWithAccuracy([pixels pixelAtX:x y:12].w, cover, 1e-5, @"%d", x);
	}
}

- (void)testThePathMovesWithTime
{
	NativePath *path = [[NativePath alloc] init];
	path.verticesAtTime = ^(CMTime time) {
		const double x = CMTimeGetSeconds(time) * 30;
		return @[ @(NSMakePoint(x, 0)), @(NSMakePoint(x + 8, 0)), @(NSMakePoint(x + 8, 48)), @(NSMakePoint(x, 48)) ];
	};
	NativeHost *host = [self hostWithPath:path];
	[host setValue:@0 of:3];
	[host setValue:@0 of:4];
	host.source = ^simd_float4(NSInteger x, NSInteger y) { return simd_make_float4(0, 0, 0, 0); };
	FxGripTilePixels *pixels = [host renderFrame:20];
	XCTAssertEqual([pixels pixelAtX:19 y:24].w, 0);
	XCTAssertEqual([pixels pixelAtX:20 y:24].w, 1);
	XCTAssertEqual([pixels pixelAtX:28 y:24].w, 0);
}

- (void)testWithoutAClosedPathTheColorOnlyTints
{
	const simd_float4 tinted = Filled(simd_make_float4(0.1f, 0.2f, 0.3f, 0.5f), simd_make_float3(1, 0, 0), 0);
	NativeAssertPixel([[[self hostWithPath:nil] renderFrame:0] pixelAtX:31 y:24], tinted, 1e-6, @"no path");
	NativePath *open = [self square];
	open.open = YES;
	NativeAssertPixel([[[self hostWithPath:open] renderFrame:0] pixelAtX:31 y:24], tinted, 1e-6, @"open path");
}

- (NSNumber *)changesOf:(NativeHost *)host
{
	id<NSSecureCoding, NSCopying> changes = nil;
	[host.effect.apiManager.metaAPIv1 getMeta:&changes forKey:@"changes" fromParameter:2];
	return (NSNumber *)changes;
}

- (void)testTheProjectKeepsHowOftenTheColorChanged
{
	NativeHost *host = [NativeHost hostWithRegisteredEffect:NSClassFromString(@"PathMasterPort")];
	XCTAssertNil([self changesOf:host]);
	[host changeValue:@[ @0, @1, @0, @1 ] of:2];
	[host changeValue:@[ @0, @0, @1, @1 ] of:2];
	XCTAssertEqualObjects([self changesOf:host], @2);

	NSObject<NSSecureCoding, NSCopying> *live = [host valueOf:kFxParameterId_InstanceMeta];
	XCTAssertNotNil(live);
	NSError *error = nil;
	NSData *saved = [NSKeyedArchiver archivedDataWithRootObject:live requiringSecureCoding:YES error:&error];
	XCTAssertNotNil(saved, @"%@", error);
	NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:saved error:&error];
	unarchiver.requiresSecureCoding = NO;
	NativeHost *reopened = [NativeHost hostWithRegisteredEffect:NSClassFromString(@"PathMasterPort") saved:@{@(kFxParameterId_InstanceMeta) : [unarchiver decodeObjectForKey:NSKeyedArchiveRootObjectKey]}];
	XCTAssertEqualObjects([self changesOf:reopened], @2);
	[reopened changeValue:@[ @1, @0, @1, @1 ] of:2];
	XCTAssertEqualObjects([self changesOf:reopened], @3);
}

@end
