#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface AuthViewV2 : UIView

+ (void)enforceLockInWindow:(UIWindow *)window onAuthenticated:(nullable dispatch_block_t)completion;
+ (BOOL)isCurrentlyLockedInWindow:(UIWindow *)window;

@end

NS_ASSUME_NONNULL_END
