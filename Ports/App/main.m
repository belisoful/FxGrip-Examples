// The app that carries the plug-ins. macOS registers them when the app is first opened.
#import <Cocoa/Cocoa.h>

int main(int argc, const char *argv[])
{
	@autoreleasepool {
		NSApplication *app = NSApplication.sharedApplication;
		[app setActivationPolicy:NSApplicationActivationPolicyRegular];
		[app activateIgnoringOtherApps:YES];
		NSAlert *alert = [[NSAlert alloc] init];
		alert.messageText = @"FxGrip Ports";
		alert.informativeText = @"The plug-ins are registered. They are in the FxGrip Ports groups of Motion's library.";
		[alert runModal];
	}
	return 0;
}
