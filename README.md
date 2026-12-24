# كلمة اليوم — لعبة كلمات عربية يومية (Flutter / أندرويد)

لعبة زي Wordle بالعربي: كل يوم كلمة من 5 حروف، 6 محاولات، تلوين الحروف، كيبورد عربي على الشاشة، إحصائيات محلية، مشاركة النتيجة، ثيمات متعددة وأصوات.

- **اسم التطبيق:** كلمة اليوم
- **applicationId:** `com.mg.wordgame`
- **المنصة:** أندرويد فقط (Flutter)
- **التصميم الافتراضي:** ثيم «بنفسجي» — خلفية بنفسجية غامقة (`#2B1B5A → #3F2B8C`) + أخضر مينت `#5BD6A8` (الحرف الصح) + أصفر `#FFC857` (الحرف الموجود) + رمادي بنفسجي `#5E4E96` (الحرف الغلط)

## الشاشات والمزايا

- **شاشة بداية:** شعار «اليوم» بمربعات مينت/أصفر + اسم «كلمة اليوم» + زر «ابدأ اللعب» + رابط «عن المصمم».
- **شاشة اللعب:**
  - شبكة 6 صفوف × 5 مربعات بحواف مدورة (12px).
  - عنوان «كلمة اليوم» في الوسط بلون أصفر/أبيض، أيقونة الإعدادات يمين وأيقونة المشاركة يسار.
  - سطر «محاولة 3 من 6» + 6 شرائط تقدّم.
  - كيبورد عربي كامل بنفس ألوان الثيم (مع إدخال ومسح).
  - تلوين الحروف: أخضر = مكان صح، أصفر = موجود في مكان تاني، رمادي بنفسجي = مش موجود.
  - تكرار الحروف بيتحسب صح (زي Wordle).
  - حركة قلب للمربعات عند التقييم.
- **النتيجة والمشاركة:** مربعات إيموجي (🟩🟨⬜) عبر `share_plus`، «الكلمة كانت …»، وتحديث الإحصائيات مرة واحدة لكل يوم.
- **الإحصائيات (محلية بـshared_preferences):** عدد اللعب، نسبة الفوز، السلسلة الحالية، أطول سلسلة، توزيع المحاولات (1–6). تخزين تقدم اليوم نفسه عشان ترجع تكمل من نفس المكان.
- **الثيمات (من الإعدادات):**
  - «بنفسجي» (الافتراضي)
  - «نيون» — بنفسجي نيون على خلفية غامقة جداً
  - «كلاسيك» — رمادي/أخضر
  - «فاتح» — خلفية فاتحة
- **الأصوات:** نقرة الحرف، صح/غلط، فوز/خسارة — ملفات WAV صغيرة مولّدة، مع مفتاح تشغيل/إيقاف في الإعدادات (`audioplayers`).
- **شاشة «عن المصمم»:** محمد جمعة — مصمم ومبرمج مواقع وتطبيقات الأندرويد، Sinai Digital، مع روابط الموقع والواتساب/الهاتف والبريد والقناة على تيليجرام.

## الكلمات اليومية (words.json على Cloudflare)

- نسخة في جذر الريبو `words.json`، ونسخة للتطبيق `app/assets/words.json`، ونسخة للنشر `cloudflare/words.json`.
- التطبيق يجيب الكلمات بالترتيب ده: الملف المدمج في التطبيق (فوري) ← ثم يحاول يجيب أحدث نسخة من الرابط ← ولو النت مش متاح يفضل على المدمج ← وفي الآخر قائمة احتياطية مدمجة في الكود.
- الرابط الافتراضي: `https://mg-wordgame.pages.dev/words.json`
- يتغير وقت البناء: `flutter build apk --release --dart-define=WORDS_URL=https://example.com/words.json`

شكل الملف:

```json
{
  "version": 1,
  "updated": "2026-12-24",
  "words": [
    {"w": "مدرسة", "date": "2026-12-24"},
    {"w": "جامعة", "date": "2026-12-25"},
    {"w": "سيارة"}
  ],
  "accepted": ["ساعات", "جديدة", "قديمة"]
}
```

- أي كلمة عليها `date` (بتوقيت الجهاز `YYYY-MM-DD`) تظهر في اليوم ده. لو مفيش تاريخ مطابق، التطبيق يختار من القائمة بترتيب اليوم.
- `accepted` كلمات إضافية مقبولة كمحاولة (اختياري).
- كل الكلمات لازم تكون 5 حروف بالكتابة العادية.

### نشر الكلمات على Cloudflare Pages

التفاصيل في `cloudflare/README.md`. باختصار:

1. من لوحة Cloudflare: Workers & Pages ← Create ← Pages ← Upload assets ← اسم المشروع `mg-wordgame` ← ارفع `words.json` و `_headers` من مجلد `cloudflare/`.
2. أو: `cd cloudflare && npx wrangler pages deploy . --project-name mg-wordgame`
3. أو جوه مشروع موجود (مثل `almaster-admin`): ارفع `words.json` جوه `admin/` واستخدم رابط المشروع.

## هيكل الريبو

```
words.json                  نسخة الكلمات الرئيسية
cloudflare/                 محتوى Cloudflare Pages (words.json + _headers + تعليمات)
.github/workflows/          بناء APK تلقائي (Build + APK)
app/                        مشروع Flutter
  pubspec.yaml
  assets/words.json         نسخة الكلمات المدمجة
  assets/images/icon.png    أيقونة التطبيق (بستايل اللعبة)
  assets/sounds/            أصوات اللعبة (WAV صغيرة)
  tool/make_icons.py        توليد أيقونات أندرويد لكل المقاسات + الأيقونة التكيفية
  android/                  إعدادات أندرويد (applicationId com.mg.wordgame، اسم عربي)
  lib/
    main.dart
    src/
      game_logic.dart       منطق التخمين والتطبيع والتواريخ والمشاركة
      words_repository.dart جلب الكلمات من Cloudflare + احتياطي
      stats_store.dart      الإحصائيات والثيم والصوت (shared_preferences)
      theme.dart            4 ثيمات (بنفسجي، نيون، كلاسيك، فاتح)
      sounds.dart           تشغيل الأصوات (audioplayers)
      start_page.dart       شاشة البداية
      game_page.dart        شاشة اللعب والإعدادات والنوافذ
      about_page.dart       عن المصمم
  test/game_logic_test.dart اختبارات منطق اللعبة
```

## البناء والتشغيل محلياً

```bash
cd app
flutter pub get
flutter run
flutter build apk --release
# APK في: app/build/app/outputs/flutter-apk/app-release.apk
```

- أول مرة على جهاز جديد (أو في CI) ممكن تولّد ملفات أندرويد الناقصة:
  `flutter create --platforms=android --org com.mg --project-name wordgame .`
- بعدها توليد الأيقونات: `python3 tool/make_icons.py` (محتاج Pillow).

## GitHub Actions (CI)

`.github/workflows/android-release.yml`:

- يشتغل مع كل push على `main`، ومع التاجات `v*`، أو يدوياً (workflow_dispatch).
- يجهز Java 17 + Flutter 3.24.5، يولّد ملفات أندرويد الناقصة والأيقونات، يعمل `flutter analyze` و `flutter test`، وبعدين يبني APK عادي و APK مقسّم per-ABI.
- يرفع الـAPKs كـArtifacts، ولو الدفع تاج `v*` ينشر GitHub Release بالـAPKs.

لإصدار: `git tag v1.0.1 && git push origin v1.0.1`

## توقيع الإصدار

- كل بناء release موقّع بمفتاح ثابت: `app/android/app/wordgame-release.jks` وبياناته في `app/android/key.properties` — عشان التحديث يتركب فوق النسخة القديمة من غير خطأ «الحزمة مش عارفة».
- الـversionCode بييجي من رقم البناء اللي بعد `+` في `app/pubspec.yaml` (مثلاً `0.2.1+3` يعني versionCode 3)؛ زوّده مع كل إصدار جديد.
- الريبو عام، فالمفتاح ده ظاهر لأي حد. ده مناسب للتوزيع المباشر والتجربة؛ لو هترفع على Google Play استخدم مفتاح رفع منفصل في Secrets.

## لسه جاي

- AdMob (يتضاف لاحقاً بأرقام الحساب).
