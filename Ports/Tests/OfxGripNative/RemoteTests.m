#import "OfxPortsHost.h"
#import <objc/runtime.h>

@interface RemoteTestsSink : NSObject <FxGripTelemetrySink>
@property (readonly) NSMutableArray<NSString *> *names;
@end

@implementation RemoteTestsSink

- (instancetype)init
{
	self = [super init];
	if (self != nil) {
		_names = [NSMutableArray array];
	}
	return self;
}

- (void)logEvent:(NSString *)name parameters:(NSDictionary<NSString *, id> *)parameters
{
	[_names addObject:name];
}

@end

@interface RemoteTests : XCTestCase
@end

@implementation RemoteTests
{
	NSURL *_folder;
	FxGripWorkflowMailbox *_mailbox;
}

// A test has no App Group, so the relay gets a folder of its own.
- (void)setUp
{
	[super setUp];
	_folder = [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES] URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES];
	_mailbox = [[FxGripWorkflowMailbox alloc] initWithRootURL:_folder];
	[self useMailbox:_mailbox];
}

- (void)tearDown
{
	[NSFileManager.defaultManager removeItemAtURL:_folder error:NULL];
	[super tearDown];
}

- (void)useMailbox:(FxGripWorkflowMailbox *)mailbox
{
	Class remote = NSClassFromString(@"RemotePort");
	IMP relay = imp_implementationWithBlock(^FxGripWorkflowRelay *(id effect) {
		return [[FxGripWorkflowRelay alloc] initWithMailbox:mailbox];
	});
	class_replaceMethod(remote, @selector(newWorkflowRelay), relay, "@@:");
}

- (OfxPortsHost *)host
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RemotePort")];
	host.source = OfxFlat(0.8f, 0.6f, 0.4f, 0.5f);
	[(id)host.effect pluginInstanceAddedToDocument];
	return host;
}

// FxGrip writes the control on the main queue.
- (NSString *)linkOf:(OfxPortsHost *)host
{
	XCTestExpectation *written = [self expectationWithDescription:@"written"];
	dispatch_async(dispatch_get_main_queue(), ^{
		[written fulfill];
	});
	[self waitForExpectations:@[ written ] timeout:5];
	return [(FxGripDictionary *)[host valueOf:2] objectForKey:kCustomAPI_StringKey];
}

- (void)testTheTint
{
	OfxPortsHost *host = [self host];
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0.8, 0.6, 0.4, 0.5, 1e-4);
	[host setValue:@[ @1, @0.5, @0.25, @1 ] of:1];
	host.scale = 0.5;
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0.8, 0.3, 0.1, 0.5, 1e-4);
}

- (void)testACompanionsDocumentSetsTheTint
{
	OfxPortsHost *host = [self host];
	// Another instance has the tint, and the companion sends what it captured there.
	OfxPortsHost *other = [self host];
	[other setValue:@[ @1, @0.5, @0.25, @1 ] of:1];
	FxGripFCPXMLDocument *document = nil;
	XCTAssertNil([other.effect.fcpxmlAPI captureDocument:&document atTime:kCMTimeZero options:FxGripFCPXMLCaptureDefault]);
	XCTAssertNotNil(document);
	NSArray<FxGripWorkflowInstanceRecord *> *records = [_mailbox instanceRecordsForPluginUUID:host.pluginUUID];
	XCTAssertGreaterThan(records.count, 0);
	XCTAssertEqualObjects(records.firstObject.pluginDisplayName, @"Remote");
	NSError *error = nil;
	XCTAssertNotNil([_mailbox enqueueDocument:document forPluginUUID:host.pluginUUID sessionID:0 sender:@"test" name:@"Red" error:&error], @"%@", error);
	XCTAssertEqual([host.effect.workflowRelay processInbox], 1);
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0.8, 0.3, 0.1, 0.5, 1e-3);
}

- (void)testACompanionsPresetSetsTheTint
{
	OfxPortsHost *host = [self host];
	OfxPortsHost *other = [self host];
	[other setValue:@[ @1, @0.5, @0.25, @1 ] of:1];
	FxGripPreset *preset = nil;
	XCTAssertNil([other.effect.apiManager.presetsAPIv1 generatePreset:&preset fromLabel:@"Red"]);
	NSError *error = nil;
	XCTAssertNotNil([_mailbox enqueuePreset:preset forPluginUUID:host.pluginUUID sessionID:0 sender:@"test" name:nil error:&error], @"%@", error);
	XCTAssertEqual([host.effect.workflowRelay processInbox], 1);
	OfxAssertPixel([[host renderFrame:0] pixelAtX:5 y:5], 0.8, 0.3, 0.1, 0.5, 1e-3);
}

- (void)testTheTelemetryGetsTwoKindsOfEvents
{
	OfxPortsHost *host = [OfxPortsHost hostWithEffect:NSClassFromString(@"RemotePort")];
	XCTAssertEqual(host.effect.googleAnalytics.sinks.count, 1);
	RemoteTestsSink *sink = [RemoteTestsSink new];
	[host.effect.googleAnalytics addSink:sink];
	[(id)host.effect pluginInstanceAddedToDocument];
	XCTAssertEqualObjects(sink.names, @[ FxGripTileableEffectAddedToDocumentName ]);
	[host changeValue:@[ @1, @0.5, @0.25, @1 ] of:1];
	XCTAssertEqualObjects(sink.names.lastObject, FxGripTileableEffectParameterChangedName);
}

- (void)testTheStatusShowsTheCompanion
{
	OfxPortsHost *host = [self host];
	XCTAssertTrue([[self linkOf:host] containsString:@"no workflow extension"], @"%@", [self linkOf:host]);
	XCTAssertTrue([_mailbox writeExtensionPresenceWithBundleIdentifier:@"example.companion" version:@"1" error:NULL]);
	XCTAssertEqual([host.effect.workflowRelay refreshStatus], FxGripWorkflowLinkStatusConnected);
	XCTAssertTrue([[self linkOf:host] containsString:@"connected"], @"%@", [self linkOf:host]);
	[self useMailbox:nil];
	host = [self host];
	XCTAssertTrue([[self linkOf:host] containsString:@"unavailable"], @"%@", [self linkOf:host]);
}

- (void)testTheRecordTurnsThePartsOn
{
	OfxPortsHost *host = [self host];
	XCTAssertNotNil(host.effect.workflowRelay);
	XCTAssertNotNil(host.effect.googleAnalytics);
	XCTAssertEqualObjects(host.effect.googleAnalytics.measurementID, @"example");
	XCTAssertNil(NSClassFromString(@"FIRAnalytics"));
	XCTAssertTrue(host.effect.isRegression);
}

@end
