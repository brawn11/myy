#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSString (BrhoAES256)
- (nullable NSString *)brho_aes256EncryptWithKey:(NSString *)key;
- (nullable NSString *)brho_aes256DecryptWithKey:(NSString *)key;
@end

@interface UserAuthManager : NSObject

@property (nonatomic, copy, readonly) NSString *brandName;
@property (nonatomic, copy, readonly) NSString *telegramHandle;
@property (nonatomic, copy, readonly) NSString *telegramAppURLString;
@property (nonatomic, copy, readonly) NSString *telegramWebURLString;
@property (nonatomic, copy, readonly) NSString *codesEndpointURLString;

+ (instancetype)sharedManager;

- (BOOL)hasValidLocalSession;
- (nullable NSString *)savedAccessCode;
- (nullable NSString *)savedExpiryDate;

- (void)verifyAccessCode:(NSString *)accessCode
              completion:(void (^)(BOOL success, NSString *message))completion;

- (void)revalidateSavedSessionWithCompletion:(void (^)(BOOL stillValid))completion;

- (void)openTelegramChat;
- (void)logout;

@end

NS_ASSUME_NONNULL_END
