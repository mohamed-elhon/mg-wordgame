# كلمة اليوم — تطبيق أندرويد (Flutter)

لعبة تخمين كلمة عربية من 5 حروف لكل يوم: 6 محاولات، تلوين الحروف (أخضر مينت = صح، أصفر = موجود، رمادي بنفسجي = غلط)، كيبورد عربي، إحصائيات محلية، مشاركة النتيجة، 4 ثيمات (بنفسجي، نيون، كلاسيك، فاتح)، وأصوات مع مفتاح تشغيل/إيقاف.

## البناء والتشغيل

```bash
cd app
flutter pub get
flutter run                 # على جهاز/محاكي أندرويد
flutter build apk --release # APK في build/app/outputs/flutter-apk/
```

- الـapplicationId: `com.mg.wordgame`
- توليد الأيقونات: `python3 tool/make_icons.py` (بعد أول `flutter create` لو مجلد `android/` لسا مش متولّد).

## رابط الكلمات

التطبيق بيقرا الكلمات من `assets/words.json` المدمج، وبعدين بيحدّثها من Cloudflare لو النت شغال. الرابط الافتراضي:

`https://mg-wordgame.pages.dev/words.json`

لتغييره وقت البناء:

```bash
flutter build apk --release --dart-define=WORDS_URL=https://example.com/words.json
```
