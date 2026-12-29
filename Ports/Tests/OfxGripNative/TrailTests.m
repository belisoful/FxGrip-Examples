#import "OfxPortsHost.h"

@interface TrailTests : XCTestCase
@end

@implementation TrailTests

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"TrailPort")];
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		const float frame = (float)round(CMTimeGetSeconds(request.requestTime) * 30);
		return OfxFlat(frame * frame, frame, 1, 1);
	};
	return host;
}

- (void)testAveragesTheFramesOfTheShutter
{
	OfxPortsHost *host = [self host];
	// Four samples of a shutter open from 8 to 12 are nearest to the frames 9 to 12.
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], (81 + 100 + 121 + 144) / 4.0, 10.5, 1, 1, 1e-3);
	XCTAssertEqual(host.requests.count, 4);
	[host changeValue:@1 of:2];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], (121 + 144 + 169 + 196) / 4.0, 12.5, 1, 1, 1e-3);
	[host changeValue:@2 of:2];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], (49 + 64 + 81 + 100) / 4.0, 8.5, 1, 1, 1e-3);
	XCTAssertTrue([host flagsOf:3] & kFxParameterFlag_DISABLED);
	[host changeValue:@3 of:2];
	XCTAssertFalse([host flagsOf:3] & kFxParameterFlag_DISABLED);
	[host setValue:@-1 of:3];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], (100 + 121 + 144 + 169) / 4.0, 11.5, 1, 1, 1e-3);
}

- (void)testMoreSamplesThanFramesWeighTheFrames
{
	OfxPortsHost *host = [self host];
	[host setValue:@2 of:1];
	[host setValue:@8 of:4];
	// Open from 9 to 11 in steps of a quarter: two samples are nearest to 9, four to 10, and two to 11.
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], (2 * 81 + 4 * 100 + 2 * 121) / 8.0, 10, 1, 1, 1e-3);
	XCTAssertEqual(host.requests.count, 3);
}

- (void)testAsManySamplesAsTheControlAllows
{
	OfxPortsHost *host = [self host];
	[host setValue:@100 of:1];
	[host setValue:@64 of:4];
	// Open from 100 to 200. Each sample is nearest to one frame.
	double squares = 0, frames = 0;
	for (int i = 0; i < 64; i++) {
		const double frame = floor(150 - 50 + 100 * (i + 0.5) / 64 + 0.5);
		squares += frame * frame / 64;
		frames += frame / 64;
	}
	OfxAssertPixel([[host renderFrame:150] pixelAtX:5 y:5], squares, frames, 1, 1, 0.02);
	XCTAssertEqual(host.requests.count, 65);
}

- (void)testAClosedShutterAndTheChannelsThatAreOffShowTheFrame
{
	OfxPortsHost *host = [self host];
	[host setValue:@NO of:5];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], 100, 10.5, 1, 1, 1e-3);
	[host setValue:@YES of:5];
	[host setValue:@0 of:1];
	OfxAssertPixel([[host renderFrame:10] pixelAtX:5 y:5], 100, 10, 1, 1, 1e-3);
}

- (void)testTheStartOfTheClipAtHalfSizeInATile
{
	OfxPortsHost *host = [self host];
	host.scale = 0.5;
	FxGripTilePixels *part = [host renderAtTime:kCMTimeZero tile:(FxRect){.left = 8, .bottom = 4, .right = 16, .top = 12}];
	// Of the frames -1 to 2, the clip has 0, 1 and 2.
	OfxAssertPixel([part pixelAtX:10 y:6], 5 / 3.0, 1, 1, 1, 1e-4);
}

@end
