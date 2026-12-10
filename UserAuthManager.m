#import "UserAuthManager.h"
#import <UIKit/UIKit.h>
#import <CommonCrypto/CommonCryptor.h>

static NSString * const kBrhoAESKey = @"MySecretKey32BytesLong!!AES256!!";
static NSString * const kSavedCodeKey = @"brho_vip_access_code";
static NSString * const kSavedTokenKey = @"brho_vip_session_token";
static NSString * const kSavedExpiryKey = @"brho_vip_expiry_date";

@implementation NSString (BrhoAES256)

- (nullable NSString *)brho_aes256EncryptWithKey:(NSString *)key {
    NSData *plainData = [self dataUsingEncoding:NSUTF8StringEncoding];
    if (!plainData) return nil;

    char keyPtr[kCCKeySizeAES256 + 1];
    bzero(keyPtr, sizeof(keyPtr));
    [key getCString:keyPtr maxLength:sizeof(keyPtr) encoding:NSUTF8StringEncoding];

    NSUInteger dataLength = [plainData length];
    size_t bufferSize = dataLength + kCCBlockSizeAES128;
    void *buffer = malloc(bufferSize);
    if (!buffer) return nil;

    size_t numBytesEncrypted = 0;
    CCCryptorStatus cryptStatus = CCCrypt(kCCEncrypt,
                                          kCCAlgorithmAES,
                                          kCCOptionPKCS7Padding,
                                          keyPtr,
                                          kCCKeySizeAES256,
                                          NULL,
                                          [plainData bytes],
                                          dataLength,
                                          buffer,
                                          bufferSize,
                                          &numBytesEncrypted);
    if (cryptStatus == kCCSuccess) {
        NSData *encryptedData = [NSData dataWithBytesNoCopy:buffer length:numBytesEncrypted];
        return [encryptedData base64EncodedStringWithOptions:0];
    }

    free(buffer);
    return nil;
}

- (nullable NSString *)brho_aes256DecryptWithKey:(NSString *)key {
    NSData *cipherData = [[NSData alloc] initWithBase64EncodedString:self options:0];
    if (!cipherData) return nil;

    char keyPtr[kCCKeySizeAES256 + 1];
    bzero(keyPtr, sizeof(keyPtr));
    [key getCString:keyPtr maxLength:sizeof(keyPtr) encoding:NSUTF8StringEncoding];

    NSUInteger dataLength = [cipherData length];
    size_t bufferSize = dataLength + kCCBlockSizeAES128;
    void *buffer = malloc(bufferSize);
    if (!buffer) return nil;

    size_t numBytesDecrypted = 0;
    CCCryptorStatus cryptStatus = CCCrypt(kCCDecrypt,
                                          kCCAlgorithmAES,
                                          kCCOptionPKCS7Padding,
                                          keyPtr,
                                          kCCKeySizeAES256,
                                          NULL,
                                          [cipherData bytes],
                                          dataLength,
                                          buffer,
                                          bufferSize,
                                          &numBytesDecrypted);
    if (cryptStatus == kCCSuccess) {
        NSData *decryptedData = [NSData dataWithBytesNoCopy:buffer length:numBytesDecrypted];
        return [[NSString alloc] initWithData:decryptedData encoding:NSUTF8StringEncoding];
    }

    free(buffer);
    return nil;
}

@end

@implementation UserAuthManager

+ (instancetype)sharedManager {
    static UserAuthManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (NSString *)brandName {
    return @"BRHO VIP";
}

- (NSString *)telegramHandle {
    return @"@xx1422";
}

- (NSString *)telegramAppURLString {
    return @"tg://resolve?domain=xx1422";
}

- (NSString *)telegramWebURLString {
    // AES-256 encrypted representation of https://t.me/xx1422
    NSString *encryptedTG = @"+rRJVPcIMVpB2sf4gQTrDhKWr/RXn29c5MOmIGRBefM=";
    NSString *decrypted = [encryptedTG brho_aes256DecryptWithKey:kBrhoAESKey];
    return decrypted ?: @"https://t.me/xx1422";
}

- (NSString *)codesEndpointURLString {
    // Direct raw URL to your GitHub repository codes.json file
    return @"https://raw.githubusercontent.com/brawn11/myy/main/codes.json";
}

- (void)openTelegramChat {
    UIApplication *app = [UIApplication sharedApplication];
    NSURL *tgAppURL = [NSURL URLWithString:self.telegramAppURLString];
    NSURL *tgWebURL = [NSURL URLWithString:self.telegramWebURLString];

    if (tgAppURL && [app canOpenURL:tgAppURL]) {
        [app openURL:tgAppURL options:@{} completionHandler:nil];
    } else if (tgWebURL) {
        [app openURL:tgWebURL options:@{} completionHandler:nil];
    }
}

- (BOOL)isDateStringValid:(nullable NSString *)expiryString {
    if (![expiryString isKindOfClass:[NSString class]] || expiryString.length == 0) {
        return YES; // No expiry specified means valid while active in JSON
    }
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateFormat = @"yyyy-MM-dd";
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    NSDate *expiryDate = [formatter dateFromString:expiryString];
    if (!expiryDate) return YES;

    // Valid through the end of the expiry day
    NSDate *endOfDay = [expiryDate dateByAddingTimeInterval:86399.0];
    return ([endOfDay compare:[NSDate date]] == NSOrderedDescending);
}

- (BOOL)hasValidLocalSession {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *code = [defaults stringForKey:kSavedCodeKey];
    NSString *token = [defaults stringForKey:kSavedTokenKey];
    NSString *expiry = [defaults stringForKey:kSavedExpiryKey];

    if (code.length == 0 || token.length == 0) {
        return NO;
    }
    return [self isDateStringValid:expiry];
}

- (nullable NSString *)savedAccessCode {
    return [[NSUserDefaults standardUserDefaults] stringForKey:kSavedCodeKey];
}

- (nullable NSString *)savedExpiryDate {
    return [[NSUserDefaults standardUserDefaults] stringForKey:kSavedExpiryKey];
}

- (NSURLRequest *)buildFreshCodesRequest {
    long long ts = (long long)([[NSDate date] timeIntervalSince1970]);
    NSString *urlWithCacheBust = [NSString stringWithFormat:@"%@?t=%lld", self.codesEndpointURLString, ts];
    NSURL *url = [NSURL URLWithString:urlWithCacheBust];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalAndRemoteCacheData
                                                       timeoutInterval:15.0];
    [request setValue:@"no-cache" forHTTPHeaderField:@"Cache-Control"];
    return request;
}

- (nullable NSDictionary *)findMatchingEntryForCode:(NSString *)inputCode inJSON:(id)jsonObject {
    if (![jsonObject isKindOfClass:[NSDictionary class]]) return nil;

    NSArray *codesList = jsonObject[@"codes"];
    if (![codesList isKindOfClass:[NSArray class]]) {
        codesList = jsonObject[@"Users"];
    }
    if (![codesList isKindOfClass:[NSArray class]]) return nil;

    for (id item in codesList) {
        if ([item isKindOfClass:[NSString class]]) {
            if ([(NSString *)item caseInsensitiveCompare:inputCode] == NSOrderedSame) {
                return @{@"code": item, @"active": @YES};
            }
        } else if ([item isKindOfClass:[NSDictionary class]]) {
            NSDictionary *dict = (NSDictionary *)item;
            NSString *entryCode = dict[@"code"] ?: dict[@"username"];
            if ([entryCode isKindOfClass:[NSString class]] &&
                [entryCode caseInsensitiveCompare:inputCode] == NSOrderedSame) {
                return dict;
            }
        }
    }
    return nil;
}

- (void)verifyAccessCode:(NSString *)accessCode
              completion:(void (^)(BOOL success, NSString *message))completion {
    NSString *trimmed = [accessCode stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        if (completion) {
            completion(NO, @"❌ الرجاء إدخال رمز الدخول أولاً");
        }
        return;
    }

    NSURLRequest *request = [self buildFreshCodesRequest];

    [[[NSURLSession sharedSession] dataTaskWithRequest:request
                                     completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || !data) {
                if (completion) {
                    completion(NO, @"❌ تعذر الاتصال بالسيرفر، تأكد من الإنترنت");
                }
                return;
            }

            NSError *jsonError = nil;
            id jsonObject = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
            if (jsonError || ![jsonObject isKindOfClass:[NSDictionary class]]) {
                if (completion) {
                    completion(NO, @"❌ خطأ في قراءة قائمة الرموز من السيرفر");
                }
                return;
            }

            NSDictionary *matched = [self findMatchingEntryForCode:trimmed inJSON:jsonObject];
            if (!matched) {
                if (completion) {
                    completion(NO, @"❌ رمز الدخول غير صحيح أو غير مسجل");
                }
                return;
            }

            id activeObj = matched[@"active"];
            if ([activeObj respondsToSelector:@selector(boolValue)] && ![activeObj boolValue]) {
                if (completion) {
                    completion(NO, @"⛔ تم إيقاف هذا الرمز من الإدارة");
                }
                return;
            }

            NSString *expiry = matched[@"expiry"] ?: matched[@"subscription_expiry"];
            if (![self isDateStringValid:expiry]) {
                if (completion) {
                    completion(NO, @"⌛ انتهت صلاحية هذا الرمز، تواصل للتجديد");
                }
                return;
            }

            NSString *canonicalCode = matched[@"code"] ?: trimmed;
            NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
            [defaults setObject:canonicalCode forKey:kSavedCodeKey];
            [defaults setObject:[[NSUUID UUID] UUIDString] forKey:kSavedTokenKey];
            if ([expiry isKindOfClass:[NSString class]] && expiry.length > 0) {
                [defaults setObject:expiry forKey:kSavedExpiryKey];
            } else {
                [defaults removeObjectForKey:kSavedExpiryKey];
            }
            [defaults synchronize];

            if (completion) {
                completion(YES, @"✅ تم تفعيل الاشتراك بنجاح — أهلاً بك في BRHO VIP");
            }
        });
    }] resume];
}

- (void)revalidateSavedSessionWithCompletion:(void (^)(BOOL stillValid))completion {
    NSString *savedCode = [self savedAccessCode];
    if (savedCode.length == 0 || ![self hasValidLocalSession]) {
        [self logout];
        if (completion) completion(NO);
        return;
    }

    NSURLRequest *request = [self buildFreshCodesRequest];
    [[[NSURLSession sharedSession] dataTaskWithRequest:request
                                     completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error || !data) {
                // Keep local valid session if temporarily offline
                if (completion) completion([self hasValidLocalSession]);
                return;
            }

            NSError *jsonError = nil;
            id jsonObject = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
            if (jsonError || ![jsonObject isKindOfClass:[NSDictionary class]]) {
                if (completion) completion([self hasValidLocalSession]);
                return;
            }

            NSDictionary *matched = [self findMatchingEntryForCode:savedCode inJSON:jsonObject];
            if (!matched) {
                [self logout];
                if (completion) completion(NO);
                return;
            }

            id activeObj = matched[@"active"];
            if ([activeObj respondsToSelector:@selector(boolValue)] && ![activeObj boolValue]) {
                [self logout];
                if (completion) completion(NO);
                return;
            }

            NSString *expiry = matched[@"expiry"] ?: matched[@"subscription_expiry"];
            if (![self isDateStringValid:expiry]) {
                [self logout];
                if (completion) completion(NO);
                return;
            }

            if (completion) completion(YES);
        });
    }] resume];
}

- (void)logout {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults removeObjectForKey:kSavedCodeKey];
    [defaults removeObjectForKey:kSavedTokenKey];
    [defaults removeObjectForKey:kSavedExpiryKey];
    [defaults synchronize];
}

@end
