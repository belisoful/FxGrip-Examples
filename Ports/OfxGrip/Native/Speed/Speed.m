// Speed: plays the clip faster or slower around one frame, and blends the frames on both sides of a time.
//
// Shows the two frames around an offset the effect computes. FxPlug has no retimers, so this is a filter that reads its
// clip at other times, which is what mayRemapTime tells the host.
#import <FxGrip/FxGrip.h>

enum { kSpeedSpeed = 1, kSpeedAnchor = 2 };

@interface SpeedPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation SpeedPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Speed",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"Plays the clip faster or slower around one frame",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"98625C6A-EBF6-4F03-AF32-5B3AFE782600",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.mayRemapTime = YES;
	}
	return self;
}

- (NSString *)shaderResourceName
{
	return @"Speed";
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)time
{
	const CMTime intoClip = CMTimeSubtract(time, self.inputStartTime);
	const double frame = [FxGripTimecode frameIndexForTime:intoClip frameDuration:self.frameDuration];
	const double anchor = [(FxGripFloatParameter *)self[kSpeedAnchor] valueAtTime:time];
	const double wanted = anchor + (frame - anchor) * [(FxGripFloatParameter *)self[kSpeedSpeed] valueAtTime:time];
	double offset = wanted - frame;
	// A time within a millionth of a frame is that frame.
	if (fabs(offset - round(offset)) < 1e-6) {
		offset = round(offset);
	}
	// Beside the ends of the clip, the frame that exists stands for both.
	const double first = floor(offset) + frame;
	if (first == self.inputDurationFrames - 1) {
		offset = floor(offset);
	} else if (first == -1) {
		offset = floor(offset) + 1;
	}
	FxGripShaderValues *values = [super shaderValuesAtTime:time];
	[values setDouble:offset forKey:@"offset"];
	return values;
}

@end
