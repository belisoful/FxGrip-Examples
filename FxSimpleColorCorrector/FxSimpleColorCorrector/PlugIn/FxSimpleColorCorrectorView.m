//
//  FxSimpleColorCorrectorView.m
//  PlugIn
//
//  Created by Apple on 10/17/18.
//  Copyright © 2018-2023 Apple Inc. All rights reserved.
//

#import "FxSimpleColorCorrectorView.h"
#import "FxSimpleColorCorrectorHSVTools.h"
#import "FxHueSaturation.h"

const size_t    kKnobSize   = 10.0;
const CGFloat   kKnobRadius = (CGFloat)kKnobSize / 2.0;
const CGFloat   kWheelRadius    = (CGFloat)kColorWheelSize / 2.0;

@implementation FxHueSaturationParameter

+ (NSString *)parameterTypeString
{
    return @"huesaturation";
}

+ (FxParameterType)parameterType
{
    return SCC_HueSaturationType;
}

+ (NSSet<Class> *)customValueClasses
{
    return [NSSet setWithObject:[FxHueSaturation class]];
}

+ (BOOL)addParameter:(NSDictionary *)parameter
            toEffect:(id<FxGripEffectHost>)effect
{
    FxHueSaturation*    defaultColor    = [[FxHueSaturation alloc] initWithHue:30.0 * M_PI / 180.0
                                                                    saturation:0.5];
    return [effect.apiManager.paramCreateAPIv5 addCustomParameterWithName:parameter.parameterName
                                                              parameterID:parameter.parameterID
                                                             defaultValue:defaultColor
                                                           parameterFlags:parameter.parameterFlags];
}

- (NSView *)newParameterView
{
    return [[FxSimpleColorCorrectorView alloc] initWithFrame:NSMakeRect(0, 0,
                                                                        kColorWheelSize,
                                                                        kColorWheelSize)
                                                andParameter:self];
}

@end

@implementation FxSimpleColorCorrectorView
{
    __weak FxHueSaturationParameter*    _parameter;
}

// Draws a simple HSV Color wheel. It holds the value constant at 1.0 and varies the hue with the
// angle, and the saturation with the distance from the center.
+ (NSImage*)hueSaturationWheel
{
    static NSImage* colorWheel  = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CGColorSpaceRef sRGB            = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGContextRef    bitmapContext   = CGBitmapContextCreate(nil,
                                                                kColorWheelSize, kColorWheelSize,
                                                                8, kColorWheelSize * 4,
                                                                sRGB,
                                                                kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(sRGB);
        
        UInt8*      baseAddr    = CGBitmapContextGetData(bitmapContext);
        NSInteger   rowBytes    = CGBitmapContextGetBytesPerRow(bitmapContext);
        for (size_t row = 0; row < kColorWheelSize; ++row)
        {
            UInt8*  nextPixel   = baseAddr + (row * rowBytes);
            for (size_t col = 0; col < kColorWheelSize; ++col)
            {
                double  x   = (double)col - kWheelRadius;
                double  y   = (double)(kColorWheelSize - row) - kWheelRadius;
                double  hue = atan2(y, x);
                double  sat = sqrt(x * x + y * y) / kWheelRadius;
                double  red     = 0.0;
                double  green   = 0.0;
                double  blue    = 0.0;
                if (sat <= 1.0)
                {
                    if (hue < 0.0)
                    {
                        hue += M_PI * 2.0;
                    }
                    HSVToRGB(hue, sat, 1.0, &red, &green, &blue);
                }
                
                double  alpha   = kWheelRadius - (sat * kWheelRadius);
                if (alpha < 0.0)
                {
                    alpha = 0.0;
                }
                else if (alpha > 1.0)
                {
                    alpha = 1.0;
                }
                *nextPixel = (UInt8)(red * alpha * 255.0);
                ++nextPixel;
                *nextPixel = (UInt8)(green * alpha * 255.0);
                ++nextPixel;
                *nextPixel = (UInt8)(blue * alpha * 255.0);
                ++nextPixel;
                *nextPixel = (UInt8)(alpha * 255.0);
                ++nextPixel;
            }
        }
        
        CGImageRef   hueSatImage = CGBitmapContextCreateImage(bitmapContext);
        colorWheel = [[NSImage alloc] initWithCGImage:hueSatImage
                                                 size:NSMakeSize(kColorWheelSize, kColorWheelSize)];
        CGContextRelease(bitmapContext);
    });
    
    return colorWheel;
}

// Draws a simple knob image for the color the user has chosen
+ (NSImage*)knobImage
{
    static NSImage* knob    = nil;
    
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CGColorSpaceRef sRGB            = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGContextRef    bitmapContext   = CGBitmapContextCreate(nil,
                                                                kKnobSize, kKnobSize,
                                                                8, kKnobSize * 4,
                                                                sRGB,
                                                                kCGImageAlphaPremultipliedLast);
        CGColorSpaceRelease(sRGB);
        
        CGRect      knobBounds  = CGRectMake(0, 0, kKnobSize, kKnobSize);
        CGPathRef   knobPath    = CGPathCreateWithEllipseInRect(knobBounds, nil);
        
        CGContextSetRGBFillColor(bitmapContext, 0.0, 0.0, 0.0, 0.0);
        CGContextFillRect(bitmapContext, knobBounds);
        
        CGContextSaveGState(bitmapContext);
        CGContextAddPath(bitmapContext, knobPath);
        CGPathRelease(knobPath);
        
        CGContextSetRGBFillColor(bitmapContext, 1.0, 1.0, 1.0, 1.0);
        CGContextFillPath(bitmapContext);
        CGContextRestoreGState(bitmapContext);
        
        CGPathRef   knobOutlinePath = CGPathCreateWithEllipseInRect(CGRectInset(knobBounds, 1.0, 1.0), nil);
        CGContextAddPath(bitmapContext, knobOutlinePath);
        CGContextSetRGBStrokeColor(bitmapContext, 0.0, 0.0, 0.0, 1.0);
        CGContextSetLineWidth(bitmapContext, 1.0);
        CGContextStrokePath(bitmapContext);
        CGPathRelease(knobOutlinePath);
        
        CGImageRef   cgKnobImage = CGBitmapContextCreateImage(bitmapContext);
        knob = [[NSImage alloc] initWithCGImage:cgKnobImage
                                           size:NSMakeSize(kKnobSize, kKnobSize)];
        CGContextRelease(bitmapContext);
    });
    
    return knob;
}

- (instancetype)initWithFrame:(NSRect)frameRect
                 andParameter:(FxHueSaturationParameter *)parameter
{
    self = [super initWithFrame:frameRect];
    
    if (self != nil)
    {
        _parameter = parameter;
        // The inspector's column can be narrower than the wheel
        self.autoresizingMask = NSViewWidthSizable;
    }
    
    return self;
}

// FxGrip calls this for the wheel in the inspector and the one in the window
- (void)updateFromCustomData:(NSObject<NSSecureCoding, NSCopying> *)value
{
    self.needsDisplay = YES;
}

// The wheel shrinks to fit a view that is smaller than it
- (NSRect)wheelRect
{
    CGFloat size    = MIN(kColorWheelSize, MIN(NSWidth(self.bounds), NSHeight(self.bounds)));
    return NSMakeRect(0, (NSHeight(self.bounds) - size) / 2.0, size, size);
}

- (void)drawRect:(NSRect)dirtyRect {
    [super drawRect:dirtyRect];
    
    // Drawing the color wheel
    NSRect  wheelRect   = [self wheelRect];
    [[FxSimpleColorCorrectorView hueSaturationWheel] drawInRect:wheelRect];
    
    // Get the hue and saturation
    FxGripOOBParameterAccess*   access  = [FxGripOOBParameterAccess access:_parameter.effect];
    FxHueSaturation*    hueSat  = (FxHueSaturation *)[_parameter valueAtTime:access.currentTime];
    [access endAction];
    
    // Draw the knob at the angle of the chosen hue and the distance of the chosen saturation
    NSRect  knobRect    = NSMakeRect(0, 0, kKnobSize, kKnobSize);
    knobRect = NSOffsetRect(knobRect, -kKnobRadius, -kKnobRadius);
    
    CGFloat radius  = NSWidth(wheelRect) / 2.0;
    CGPoint knobPt  = CGPointMake(NSMidX(wheelRect) + hueSat.saturation * radius * cos(hueSat.hue),
                                  NSMidY(wheelRect) + hueSat.saturation * radius * sin(hueSat.hue));
    knobRect = NSOffsetRect(knobRect, knobPt.x, knobPt.y);
    [[FxSimpleColorCorrectorView knobImage] drawInRect:knobRect];
}

// Because custom views are hosted in an overlay window, the first click on them will normally
// just make the overlay window be the key window, and it will require a second click in order
// to actually tell the view to start repsonding. By returning YES from this method, the first
// click begins user interaction with the view.
- (BOOL)acceptsFirstMouse:(NSEvent *)event
{
    return YES;
}

// Handle mouse events
- (void)mouseDown:(NSEvent *)event
{
    FxGripOOBParameterAccess*   access  = [FxGripOOBParameterAccess access:_parameter.effect];
    [_parameter.effect.apiManager.undoAPIv1 startUndoGroup:@"Update Color Wheel"];
    [access endAction];
    [self mouseDragged:event];
}

- (void)mouseDragged:(NSEvent *)event
{
    NSPoint clickPoint  = [self convertPoint:event.locationInWindow
                                    fromView:nil];

    NSRect  wheelRect   = [self wheelRect];
    NSPoint delta   = { clickPoint.x - NSMidX(wheelRect), clickPoint.y - NSMidY(wheelRect) };
    double  distance    = sqrt(delta.x * delta.x + delta.y * delta.y);
    distance /= NSWidth(wheelRect) / 2.0;
    if (distance > 1.0)
    {
        distance = 1.0;
    }
    
    double  hueRadians  = atan2(delta.y, delta.x);
    if (hueRadians < 0.0)
    {
        hueRadians += M_PI * 2.0;
    }
    
    FxGripOOBParameterAccess*   access  = [FxGripOOBParameterAccess access:_parameter.effect];
    FxHueSaturation*    newHueSat   = [[FxHueSaturation alloc] initWithHue:hueRadians
                                                                saturation:distance];
    [_parameter setValue:newHueSat
                  atTime:access.currentTime];
    [access endAction];
    
    self.needsDisplay = YES;
}

- (void)mouseUp:(NSEvent *)event
{
    [self mouseDragged:event];
    
    FxGripOOBParameterAccess*   access  = [FxGripOOBParameterAccess access:_parameter.effect];
    [_parameter.effect.apiManager.undoAPIv1 endUndoGroup];
    [access endAction];
}

- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    NSString *chars = [event characters];
    NSEventModifierFlags flags = ([event modifierFlags] & (NSEventModifierFlagShift |
                                                           NSEventModifierFlagControl |
                                                           NSEventModifierFlagOption |
                                                           NSEventModifierFlagCommand));
    
    if (([chars isEqualToString:@"z"] || ([chars isEqualToString:@"Z"])) &&
        ((flags == NSEventModifierFlagCommand) ||
         (flags == (NSEventModifierFlagShift | NSEventModifierFlagCommand))))
    {
        FxGripOOBParameterAccess*   access  = [FxGripOOBParameterAccess access:_parameter.effect];
        NSError *err = nil;
        [_parameter.effect.apiManager.commandAPIv2 performCommand:(flags == NSEventModifierFlagCommand) ? kFxCommand_Undo : kFxCommand_Redo
                                                            error:&err];
        [access endAction];
        
        return YES;
    }
    
    return NO;
}

@end
