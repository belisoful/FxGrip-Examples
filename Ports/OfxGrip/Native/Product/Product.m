// Product: what a plug-in for sale has around its picture.
//
// Shows four features that FxGrip loads for a key of the registration record:
// - Licensing: a trial, after which the frames carry a watermark.
// - Versioning: a project saved by version 1 keeps its look.
// - The About menu: a link and a text.
// - The debug menu, which shows the hidden controls and tries each license status. A release build has none.
#import <FxGrip/FxGrip.h>

enum { kProductGain = 1, kProductClip = 2, kProductGainOfVersion1 = 3 };

@interface ProductPort : FxGripShaderEffect <FxGripRegisteredPlugin>
@end

@implementation ProductPort

+ (id)registeredPlugInInformation:(id<FxGripRegisteringGroups>)groupRegistrar
{
	return @{
		@"className" : NSStringFromClass(self),
		@"displayName" : @"Product",
		@"group" : @"0C3E8B7A-3D0C-4D0E-9C57-5C9B0C2B1A02",
		@"groupName" : @"FxGrip Ports: OfxGrip Native",
		@"infoString" : @"A gain with a trial, a version, an About menu, and a debug menu",
		@"protocolNames" : @[ @"FxFilter" ],
		@"uuid" : @"D9F7CA27-1027-4836-971E-AFF73F906E73",
		@"version" : @2000,
		kProPlugPlugInX_LicensingProperty : @{
			kFxGripLicensingProperty_Provider : kFxGripLicensingProviderName_Trial,
			kFxGripLicensingProperty_TrialDays : @14,
			kFxGripLicensingProperty_ProductID : @YES,
			kFxGripLicensingProperty_WatermarkUnlicensed : @YES,
			kFxGripLicensingProperty_WatermarkTrial : @NO,
		},
		kProPlugPlugInX_DebugMenuProperty : @YES,
		kProPlugPlugInX_AboutMenuProperty : @{
			FxGripAboutMenuNameKey : @"About",
			FxGripAboutMenuMainTextKey : @"Product 2.0",
			FxGripAboutMenuItemsKey : @[
				@{ FxGripAboutEntryLabelKey : @"Website", FxGripAboutEntryUrlKey : @"https://example.com/product" },
				@{ FxGripAboutEntryLabelKey : @"Credits", FxGripAboutEntryKindKey : FxGripAboutEntryKindDialog, FxGripAboutEntryDialogTextKey : @"Made with FxGrip." },
			],
		},
	};
}

- (NSString *)shaderResourceName
{
	return @"Product";
}

- (BOOL)allowsDebugFeatures
{
#ifdef DEBUG
	return YES;
#else
	return NO;
#endif
}

// Version 1 clipped to white, and had its gain in another parameter.
- (BOOL)upgradeFromVersion:(unsigned int)fromVersion currentVersion:(unsigned int)currentVersion error:(NSError **)error
{
	if (fromVersion >= 2000) {
		return YES;
	}
	id<FxParameterRetrievalAPI_v6> read = self.apiManager.paramGetAPIv6;
	id<FxParameterSettingAPI_v5> write = self.apiManager.paramSetAPIv5;
	double gain = 1;
	return [read getFloatValue:&gain fromParameter:kProductGainOfVersion1 atTime:kCMTimeZero]
		&& [write setFloatValue:gain toParameter:kProductGain atTime:kCMTimeZero]
		&& [write setBoolValue:YES toParameter:kProductClip atTime:kCMTimeZero];
}

@end
