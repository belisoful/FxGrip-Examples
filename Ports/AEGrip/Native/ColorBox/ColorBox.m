// Color Box: a drag in a box picks a color, which tints the picture.
//
// Shows a parameter of the effect's own with its own control in the inspector. The value holds the place of the
// pick, and FxGripInterpolatingDictionary animates it. The effect works the color out of it for the shader.
#import <FxGrip/FxGrip.h>

static const FxParameterId kPick = 1;
static NSString *const kX = @"x";
static NSString *const kY = @"y";

// The color at a place in the box, which counts from the upper left. Red grows to the right, blue downward, and
// green with both.
static NSArray<NSNumber *> *ColorAt(NSDictionary *pick)
{
	const double x = [pick[kX] doubleValue];
	const double y = [pick[kY] doubleValue];
	return @[ @(x), @(fmod(x + y, 1)), @(y) ];
}

#pragma mark - The parameter

@interface ColorBoxParameter : FxGripCustomParameter
@end

@interface ColorBoxView : NSView <FxGripCustomViewDataDelegate>
@property (weak) ColorBoxParameter *parameter;
@property (copy) NSDictionary *pick;
@end

@implementation ColorBoxParameter

+ (NSString *)parameterTypeString { return @"colorbox"; }
+ (FxParameterType)parameterType { return 1000; }

+ (NSSet<Class> *)customValueClasses
{
	return [FxGripInterpolatingDictionary.classesForParameter.set setByAddingObject:FxGripInterpolatingDictionary.class];
}

+ (NSObject<NSSecureCoding, NSCopying> *)defaultCustomValueForParameter:(NSDictionary *)parameter
{
	return [FxGripInterpolatingDictionary dictionaryWithDictionary:@{kX : @0.0, kY : @0.0}];
}

- (NSView *)newParameterView
{
	ColorBoxView *view = [[ColorBoxView alloc] initWithFrame:NSMakeRect(0, 0, 150, 150)];
	view.parameter = self;
	return view;
}

@end

// The box in the color it picks, with a mark at the place.
@implementation ColorBoxView

- (BOOL)isFlipped { return YES; }

- (void)updateFromCustomData:(NSObject<NSSecureCoding, NSCopying> *)value
{
	if ([value isKindOfClass:FxGripDictionary.class]) {
		self.pick = ((FxGripDictionary *)value).data;
		self.needsDisplay = YES;
	}
}

- (void)drawRect:(NSRect)dirtyRect
{
	NSArray<NSNumber *> *color = ColorAt(self.pick);
	[[NSColor colorWithSRGBRed:color[0].doubleValue green:color[1].doubleValue blue:color[2].doubleValue alpha:1] setFill];
	NSRectFill(self.bounds);
	const NSPoint at = {[self.pick[kX] doubleValue] * NSWidth(self.bounds), [self.pick[kY] doubleValue] * NSHeight(self.bounds)};
	[NSColor.whiteColor setStroke];
	[[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(at.x - 4, at.y - 4, 8, 8)] stroke];
}

- (void)take:(NSEvent *)event
{
	const NSPoint at = [self convertPoint:event.locationInWindow fromView:nil];
	FxGripInterpolatingDictionary *pick = [FxGripInterpolatingDictionary dictionaryWithDictionary:@{
		kX : @(MIN(MAX(at.x / NSWidth(self.bounds), 0), 1)),
		kY : @(MIN(MAX(at.y / NSHeight(self.bounds), 0), 1)),
	}];
	[self.parameter editValue:pick];
	[self updateFromCustomData:pick];
}

// One drag is one step of Undo.
- (void)mouseDown:(NSEvent *)event
{
	[self.parameter beginEditNamed:@"Color Box"];
	[self take:event];
}

- (void)mouseDragged:(NSEvent *)event { [self take:event]; }

- (void)mouseUp:(NSEvent *)event { [self.parameter endEdit]; }

@end

#pragma mark - The effect

@interface ColorBoxPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ColorBoxPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Color Box",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Tints the picture with a color picked in a box",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"C94B6A5F-4DBB-4E6E-9C0C-436416E0D509",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = NO;
		self.pixelTransformSupport = kFxPixelTransform_Full;
		[self registerParameterType:ColorBoxParameter.class];
	}
	return self;
}

- (NSString *)shaderResourceName
{
	return @"ColorBox";
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
	FxGripShaderValues *values = [super shaderValuesAtTime:renderTime];
	FxGripDictionary *pick = (FxGripDictionary *)[(ColorBoxParameter *)self[kPick] valueAtTime:renderTime];
	[values setComponents:ColorAt(pick.data) forKey:@"color"];
	return values;
}

@end
