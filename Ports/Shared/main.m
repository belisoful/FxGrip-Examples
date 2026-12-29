// The entry point of each plug-in bundle. FxGrip's dynamic registrar finds the effect classes.
#import <FxGrip/FxGrip.h>

int main(int argc, const char *argv[])
{
	[FxPrincipal startServicePrincipalWithDelegate:FxGripPrincipalDelegate.sharedInstance];
}
