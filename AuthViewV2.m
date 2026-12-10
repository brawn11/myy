#import "AuthViewV2.h"
#import "UserAuthManager.h"
#import <QuartzCore/QuartzCore.h>

@interface AuthViewV2 () <UITextFieldDelegate>
@property (nonatomic, strong) UIView *containerView;
@property (nonatomic, strong) UITextField *codeField;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *loginButton;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, copy, nullable) dispatch_block_t onAuthenticated;
@property (nonatomic, assign) BOOL canDismissAfterAuth;
@end

@implementation AuthViewV2

+ (BOOL)isCurrentlyLockedInWindow:(UIWindow *)window {
    if (!window) return NO;
    for (UIView *sub in window.subviews) {
        if ([sub isKindOfClass:[AuthViewV2 class]]) {
            return YES;
        }
    }
    return NO;
}

+ (void)enforceLockInWindow:(UIWindow *)window onAuthenticated:(nullable dispatch_block_t)completion {
    if (!window) return;

    for (UIView *sub in window.subviews) {
        if ([sub isKindOfClass:[AuthViewV2 class]]) {
            [window bringSubviewToFront:sub];
            return;
        }
    }

    AuthViewV2 *lockView = [[AuthViewV2 alloc] initWithFrame:window.bounds];
    lockView.onAuthenticated = completion;
    [window addSubview:lockView];
    [window bringSubviewToFront:lockView];
    [lockView animateIn];
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.canDismissAfterAuth = NO;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        self.userInteractionEnabled = YES;
        [self setupBackdrop];
        [self setupUI];
    }
    return self;
}

- (void)setupBackdrop {
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThickMaterialDark];
    UIVisualEffectView *blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
    blurView.frame = self.bounds;
    blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:blurView];
}

- (void)setupUI {
    CGFloat width = MIN(self.bounds.size.width - 36.0, 345.0);
    CGFloat height = 355.0;

    self.containerView = [[UIView alloc] initWithFrame:CGRectMake((self.bounds.size.width - width) / 2.0,
                                                                  (self.bounds.size.height - height) / 2.0,
                                                                  width,
                                                                  height)];
    self.containerView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
                                          UIViewAutoresizingFlexibleRightMargin |
                                          UIViewAutoresizingFlexibleTopMargin |
                                          UIViewAutoresizingFlexibleBottomMargin;
    self.containerView.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.14 alpha:0.99];
    self.containerView.layer.cornerRadius = 24.0;
    self.containerView.layer.borderWidth = 1.8;
    self.containerView.layer.borderColor = [UIColor colorWithRed:0.44 green:0.28 blue:0.90 alpha:0.90].CGColor;
    self.containerView.layer.shadowColor = [UIColor blackColor].CGColor;
    self.containerView.layer.shadowOpacity = 0.55;
    self.containerView.layer.shadowRadius = 20.0;
    self.containerView.layer.shadowOffset = CGSizeMake(0, 10);
    [self addSubview:self.containerView];

    // Lock Icon / VIP Badge
    UILabel *lockBadge = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, width - 40, 26)];
    lockBadge.text = @"🔒 BRHO VIP";
    lockBadge.textAlignment = NSTextAlignmentCenter;
    lockBadge.font = [UIFont boldSystemFontOfSize:13.5];
    lockBadge.textColor = [UIColor colorWithRed:1.0 green:0.84 blue:0.35 alpha:1.0];
    [self.containerView addSubview:lockBadge];

    // Title: نظام تسجيل الدخول
    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 48, width - 40, 32)];
    titleLabel.text = @"نظام تسجيل الدخول";
    titleLabel.textAlignment = NSTextAlignmentCenter;
    titleLabel.font = [UIFont boldSystemFontOfSize:21.0];
    titleLabel.textColor = [UIColor whiteColor];
    [self.containerView addSubview:titleLabel];

    // Subtitle: يرجى إدخال رمز الاشتراك للمتابعة
    UILabel *subtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 82, width - 40, 22)];
    subtitleLabel.text = @"يرجى إدخال رمز الاشتراك للمتابعة";
    subtitleLabel.textAlignment = NSTextAlignmentCenter;
    subtitleLabel.font = [UIFont systemFontOfSize:13.5];
    subtitleLabel.textColor = [UIColor colorWithWhite:0.75 alpha:1.0];
    [self.containerView addSubview:subtitleLabel];

    // Access Code TextField
    self.codeField = [[UITextField alloc] initWithFrame:CGRectMake(24, 116, width - 48, 48)];
    self.codeField.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.08];
    self.codeField.layer.cornerRadius = 14.0;
    self.codeField.layer.borderWidth = 1.2;
    self.codeField.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.20].CGColor;
    self.codeField.textColor = [UIColor whiteColor];
    self.codeField.textAlignment = NSTextAlignmentCenter;
    self.codeField.font = [UIFont boldSystemFontOfSize:16.0];
    self.codeField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.codeField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.codeField.returnKeyType = UIReturnKeyDone;
    self.codeField.delegate = self;
    self.codeField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"أدخل رمز الدخول هنا"
                                                                           attributes:@{
        NSForegroundColorAttributeName: [UIColor colorWithWhite:0.55 alpha:1.0]
    }];
    [self.containerView addSubview:self.codeField];

    // Status message label
    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(18, 170, width - 36, 26)];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
    self.statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.42 blue:0.42 alpha:1.0];
    self.statusLabel.adjustsFontSizeToFitWidth = YES;
    self.statusLabel.minimumScaleFactor = 0.75;
    [self.containerView addSubview:self.statusLabel];

    // Button 1: تسجيل دخول
    self.loginButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.loginButton.frame = CGRectMake(24, 202, width - 48, 48);
    self.loginButton.backgroundColor = [UIColor colorWithRed:0.44 green:0.28 blue:0.90 alpha:1.0];
    self.loginButton.layer.cornerRadius = 14.0;
    [self.loginButton setTitle:@"تسجيل دخول" forState:UIControlStateNormal];
    [self.loginButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.loginButton.titleLabel.font = [UIFont boldSystemFontOfSize:17.0];
    [self.loginButton addTarget:self action:@selector(handleLoginTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.containerView addSubview:self.loginButton];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = [UIColor whiteColor];
    self.spinner.center = CGPointMake(width - 46, 226);
    self.spinner.hidesWhenStopped = YES;
    [self.containerView addSubview:self.spinner];

    // Button 2: اضغط هنا للاشتراك (Redirects directly to Telegram chat @xx1422)
    UIButton *subscribeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    subscribeBtn.frame = CGRectMake(24, 260, width - 48, 46);
    subscribeBtn.backgroundColor = [UIColor colorWithRed:0.13 green:0.62 blue:0.96 alpha:1.0];
    subscribeBtn.layer.cornerRadius = 14.0;
    [subscribeBtn setTitle:@"اضغط هنا للاشتراك" forState:UIControlStateNormal];
    [subscribeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    subscribeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16.0];
    [subscribeBtn addTarget:self action:@selector(openTelegramSubscribe) forControlEvents:UIControlEventTouchUpInside];
    [self.containerView addSubview:subscribeBtn];

    // Footer note (No close button anywhere!)
    UILabel *footerLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 316, width - 40, 22)];
    footerLabel.text = @"عند الاستفسار او حدوث مشكله @xx1422";
    footerLabel.textAlignment = NSTextAlignmentCenter;
    footerLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightMedium];
    footerLabel.textColor = [UIColor colorWithWhite:0.60 alpha:1.0];
    [self.containerView addSubview:footerLabel];
}

// Strict anti-dismissal overrides: prevents hiding or removing until authenticated
- (void)setHidden:(BOOL)hidden {
    if (!self.canDismissAfterAuth && hidden) {
        [super setHidden:NO];
        return;
    }
    [super setHidden:hidden];
}

- (void)setAlpha:(CGFloat)alpha {
    if (!self.canDismissAfterAuth && alpha < 1.0 && self.superview != nil) {
        [super setAlpha:1.0];
        return;
    }
    [super setAlpha:alpha];
}

- (void)removeFromSuperview {
    if (!self.canDismissAfterAuth) {
        return;
    }
    [super removeFromSuperview];
}

- (void)animateIn {
    [super setAlpha:0.0];
    self.containerView.transform = CGAffineTransformMakeScale(0.88, 0.88);
    [UIView animateWithDuration:0.28 animations:^{
        [super setAlpha:1.0];
        self.containerView.transform = CGAffineTransformIdentity;
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self handleLoginTapped];
    return YES;
}

- (void)shakeContainer {
    CAKeyframeAnimation *shake = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
    shake.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    shake.duration = 0.45;
    shake.values = @[@(-10), @(10), @(-8), @(8), @(-5), @(5), @(0)];
    [self.containerView.layer addAnimation:shake forKey:@"shake"];
}

- (void)handleLoginTapped {
    [self.codeField resignFirstResponder];
    self.loginButton.enabled = NO;
    [self.spinner startAnimating];
    self.statusLabel.text = @"جاري التحقق من الرمز...";
    self.statusLabel.textColor = [UIColor colorWithWhite:0.80 alpha:1.0];

    [[UserAuthManager sharedManager] verifyAccessCode:self.codeField.text ?: @""
                                           completion:^(BOOL success, NSString *message) {
        self.loginButton.enabled = YES;
        [self.spinner stopAnimating];
        self.statusLabel.text = message;

        if (success) {
            self.statusLabel.textColor = [UIColor colorWithRed:0.35 green:0.92 blue:0.55 alpha:1.0];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                self.canDismissAfterAuth = YES;
                [UIView animateWithDuration:0.22 animations:^{
                    [super setAlpha:0.0];
                } completion:^(BOOL finished) {
                    [self removeFromSuperview];
                    if (self.onAuthenticated) {
                        self.onAuthenticated();
                    }
                }];
            });
        } else {
            self.statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.42 blue:0.42 alpha:1.0];
            [self shakeContainer];
        }
    }];
}

- (void)openTelegramSubscribe {
    [[UserAuthManager sharedManager] openTelegramChat];
}

@end
