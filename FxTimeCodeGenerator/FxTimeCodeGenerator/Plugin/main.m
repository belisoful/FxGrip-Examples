#import <FxGrip/FxGrip.h>

int main(int argc, const char *argv[])
{
    [FxPrincipal startServicePrincipalWithDelegate:[FxGripPrincipalDelegate sharedInstance]];
}
