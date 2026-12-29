#import "OfxPortsHost.h"

@interface DissolveTransitionTests : XCTestCase
@end

@implementation DissolveTransitionTests

- (void)testDissolvesFasterThanProgress
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"DissolveTransitionPort")];
	host.source = OfxFlat(0.8f, 0.4f, 0, 1);
	host.sourceForRequest = ^PortsPixels(FxImageTileRequest *request) {
		return request.parameterID == 1 ? OfxFlat(0, 0.2f, 1, 0.5f) : nil;
	};
	[host setValue:@0.25 of:2];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0.6, 0.35, 0.25, 0.875, 1e-5);
	[host setValue:@2 of:3];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0.4, 0.3, 0.5, 0.75, 1e-5);
	[host setValue:@5 of:3];
	host.scale = 0.5;
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0, 0.2, 1, 0.5, 1e-5);
}

@end
