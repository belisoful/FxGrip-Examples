// Remote: a tint that a companion sets while the host runs.
//
// Shows three parts of FxGrip that a key of the registration record turns on:
// - `workflow`: the instance takes FCPXML documents from a folder it shares with a companion, a workflow
//   extension of Final Cut Pro. The folder is in the App Group of the plug-in. Without that entitlement the
//   Companion control says so, and nothing arrives. FxGrip keeps that control up to date.
// - `googleanalytics`: telemetry through Firebase. This plug-in does not link it, so nothing leaves the
//   computer. A sink of its own writes the events to the log instead.
// - `regression`: a debug build lists mistakes of the record in the log.
#import <FxGrip/FxGrip.h>

enum { kRemoteLink = 2 };

// Writes each event to the log. A product sends it to its server, once the user agreed.
@interface RemotePortTelemetry : NSObject <FxGripTelemetrySink>
@end

@implementation RemotePortTelemetry

- (void)logEvent:(NSString *)name parameters:(NSDictionary<NSString *, id> *)parameters
{
	NSLog(@"Telemetry for example: %@ %@", name, parameters);
}

@end

@interface RemotePort : FxGripShaderEffect <FxGripRegisteredPlugin, FxCustomParameterViewHost_v2>
@end

@implementation RemotePort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Remote",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"A tint that a companion sets",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"F0FAA774-29A8-49CD-832D-1D6D8BD74EE0",
		@"version" : @1000,
		kProPlugPlugInX_WorkflowProperty : @{ kFxGripWorkflowProperty_StatusParameterID : @(kRemoteLink) },
		kProPlugPlugInX_GoogleAnalyticsProperty : @"example",
		kProPlugPlugInX_RegressionProperty : @YES,
	};
}

- (NSString *)shaderResourceName
{
	return @"Remote";
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		[self.googleAnalytics addSink:[RemotePortTelemetry new]];
		// FxGrip hands on the arrival in a document by itself, and no change of a parameter.
		[self.googleAnalytics addCaptureRule:@"name == %@" outcome:YES priority:0, FxGripTileableEffectParameterChangedName];
	}
	return self;
}

@end
