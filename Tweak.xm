#import <UIKit/UIKit.h>
#import "UserAuthManager.h"
#import "BrhoBannerView.h"
#import "AuthViewV2.h"

static BOOL gWelcomeShownThisLaunch = NO;

static UIWindow *BrhoActiveKeyWindow(void) {
    UIWindow *foundWindow = nil;
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive &&
                [scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                for (UIWindow *w in windowScene.windows) {
                    if (w.isKeyWindow) {
                        foundWindow = w;
                        break;
                    }
                }
                if (!foundWindow && windowScene.windows.count > 0) {
                    foundWindow = windowScene.windows.firstObject;
                }
            }
            if (foundWindow) break;
        }
    }
    if (!foundWindow) {
        foundWindow = [UIApplication sharedApplication].keyWindow;
    }
    return foundWindow;
}

static void BrhoProceedAfterWelcome(UIWindow *window) {
    if (!window) return;
    UserAuthManager *auth = [UserAuthManager sharedManager];

    if (![auth hasValidLocalSession]) {
        // Not logged in -> Enforce strict non-bypassable subscription/login screen
        [AuthViewV2 enforceLockInWindow:window onAuthenticated:nil];
    } else {
        // Already logged in -> Re-verify against GitHub codes.json in case admin revoked or expired the code
        [auth revalidateSavedSessionWithCompletion:^(BOOL stillValid) {
            if (!stillValid) {
                UIWindow *currentWindow = BrhoActiveKeyWindow() ?: window;
                [AuthViewV2 enforceLockInWindow:currentWindow onAuthenticated:nil];
            }
        }];
    }
}

static void BrhoRunLaunchFlow(void) {
    UIWindow *window = BrhoActiveKeyWindow();
    if (!window) return;

    // If subscription lock is already active, keep it on top
    if ([AuthViewV2 isCurrentlyLockedInWindow:window]) {
        [AuthViewV2 enforceLockInWindow:window onAuthenticated:nil];
        return;
    }

    // Step 1: Always show Welcome Banner first upon opening the app
    if (!gWelcomeShownThisLaunch) {
        gWelcomeShownThisLaunch = YES;
        [BrhoBannerView showInWindow:window onSkipTapped:^{
            // Step 2: Immediately upon tapping "تخطي", show Subscription/Login screen
            UIWindow *activeWin = BrhoActiveKeyWindow() ?: window;
            BrhoProceedAfterWelcome(activeWin);
        }];
    } else {
        BrhoProceedAfterWelcome(window);
    }
}

%ctor {
    @autoreleasepool {
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification * _Nonnull note) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                BrhoRunLaunchFlow();
            });
        }];
    }
}
