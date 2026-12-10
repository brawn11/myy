# BrhoTweak VIP & Web Admin Panel (`@xx1422`)

حزمة متكاملة لتويك **BRHO VIP** مع لوحة تحكم ويب (`index.html`) لإدارة رموز الاشتراك في ملف `codes.json` مباشرة عبر GitHub API.

## محتويات الحزمة الكاملة
- `index.html`: لوحة تحكم الويب المتطورة لإضافة وتعديل وإيقاف وحذف الرموز ومزامنتها مباشرة مع GitHub.
- `codes.json`: قاعدة بيانات رموز الاشتراك بصيغة JSON.
- `Tweak.xm`: نقطة تشغيل التويك وإدارة تسلسل الترحيب وقفل الاشتراك.
- `BrhoBannerView.h / .m`: الواجهة الترحيبية الأولى (`اهلا بك ( تم فتح جميع المزايا ) BRHO VIP` + `@xx1422` + زر `تخطي`).
- `AuthViewV2.h / .m`: شاشة قفل الاشتراك الإجبارية غير القابلة للإغلاق.
- `UserAuthManager.h / .m`: وحدة التحقق الحي من الرموز عبر GitHub وتشفير البيانات.
- `Makefile` / `control` / `BrhoTweak.plist`: ملفات بناء مشروع Theos.
- `.github/workflows/build.yml`: ملف البناء التلقائي لملف `BrhoTweak.dylib`.
