// ColorGrid: nine colors tint nine parts of the frame.
//
// Shows a parameter of the effect's own type and the control that edits it: nine color wells, which open the
// system's color picker. FxGripInterpolatingDictionary saves, copies, and animates the colors.
#import <FxGrip/FxGrip.h>

static const FxParameterId kGrid = 1;
static NSString *const kCells = @"cells";
static const CGFloat kSide = 203;

#pragma mark - The parameter

@interface ColorGridParameter : FxGripCustomParameter
@end

@interface ColorGridView : NSView <FxGripCustomViewDataDelegate>
- (instancetype)initWithParameter:(ColorGridParameter *)parameter;
@end

@implementation ColorGridParameter

+ (NSString *)parameterTypeString { return @"colorgrid"; }
+ (FxParameterType)parameterType { return 1001; }

+ (NSSet<Class> *)customValueClasses
{
	return [FxGripInterpolatingDictionary.classesForParameter.set setByAddingObject:FxGripInterpolatingDictionary.class];
}

// The colors row by row from the upper left.
+ (NSObject<NSSecureCoding, NSCopying> *)defaultCustomValueForParameter:(NSDictionary *)parameter
{
	NSMutableArray<NSArray<NSNumber *> *> *cells = [NSMutableArray array];
	for (int i = 0; i < 9; i++) {
		const double part = i / 8.0;
		[cells addObject:@[ @(part), @(1 - part), i % 2 == 0 ? @1.0 : @0.0 ]];
	}
	return [FxGripInterpolatingDictionary dictionaryWithDictionary:@{kCells : cells}];
}

- (NSView *)newParameterView
{
	return [[ColorGridView alloc] initWithParameter:self];
}

@end

@implementation ColorGridView

- (instancetype)initWithParameter:(ColorGridParameter *)parameter
{
	self = [super initWithFrame:NSMakeRect(0, 0, kSide, kSide)];
	if (self != nil) {
		__weak ColorGridParameter *grid = parameter;
		const CGFloat side = kSide / 3;
		for (int i = 0; i < 9; i++) {
			FxGripColorWell *well = [[FxGripColorWell alloc] initWithFrame:NSMakeRect(i % 3 * side, i / 3 * side, side, side)];
			well.bordered = NO;
			well.tag = i;
			well.effect = parameter.effect;
			well.undoName = @"Color Grid";
			well.changeHandler = ^(NSColor *color, CMTime time) {
				NSMutableArray<NSArray<NSNumber *> *> *cells = [((FxGripDictionary *)[grid valueAtTime:time]).data[kCells] mutableCopy];
				cells[i] = @[ @(color.redComponent), @(color.greenComponent), @(color.blueComponent) ];
				[grid setValue:[FxGripInterpolatingDictionary dictionaryWithDictionary:@{kCells : cells}] atTime:time];
			};
			[self addSubview:well];
		}
	}
	return self;
}

- (BOOL)isFlipped { return YES; }

- (void)updateFromCustomData:(NSObject<NSSecureCoding, NSCopying> *)value
{
	if (![value isKindOfClass:FxGripDictionary.class]) {
		return;
	}
	NSArray<NSArray<NSNumber *> *> *cells = ((FxGripDictionary *)value).data[kCells];
	for (NSColorWell *well in self.subviews) {
		NSArray<NSNumber *> *cell = cells[well.tag];
		well.color = [NSColor colorWithSRGBRed:cell[0].doubleValue green:cell[1].doubleValue blue:cell[2].doubleValue alpha:1];
	}
}

@end

#pragma mark - The effect

@interface ColorGridPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ColorGridPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"ColorGrid",
		@"group" : @"6E1C2A52-6B0D-4B1C-9E0A-3C9B6D6F2B14",
		@"groupName" : @"FxGrip Ports: AEGrip Native",
		@"infoString" : @"Tints nine parts of the picture",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"087EDFE6-910F-4CDA-9734-ECAFDDCAB624",
		@"version" : @1000,
	};
}

- (instancetype)initWithAPIManager:(id<PROAPIAccessing>)apiManager
{
	self = [super initWithAPIManager:apiManager];
	if (self != nil) {
		self.changesOutputSize = NO;
		[self registerParameterType:ColorGridParameter.class];
	}
	return self;
}

- (NSString *)shaderResourceName
{
	return @"ColorGrid";
}

- (FxGripShaderValues *)shaderValuesAtTime:(CMTime)renderTime
{
	FxGripShaderValues *values = [super shaderValuesAtTime:renderTime];
	FxGripDictionary *grid = (FxGripDictionary *)[(ColorGridParameter *)self[kGrid] valueAtTime:renderTime];
	NSArray<NSArray<NSNumber *> *> *cells = grid.data[kCells];
	[values setArrayComponents:[cells valueForKeyPath:@"@unionOfArrays.self"] forKey:kCells];
	return values;
}

@end
