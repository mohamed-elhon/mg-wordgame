# نشر الكلمات ولوحة الترتيب على Cloudflare

المجلد ده فيه حاجتين:

1. `words.json` + `_headers` → موقع Pages للكلمات (قواميس عربي وإنجليزي).
2. `worker/` → Cloudflare Worker + D1 لـ«لوحة الترتيب» الأسبوعية.

## 1) ملف الكلمات (Cloudflare Pages)

### طريقة النشر السريعة

من لوحة Cloudflare: Workers & Pages ← Create ← Pages ← Upload assets.
اسم المشروع `mg-wordgame` عشان الرابط يطلع `https://mg-wordgame.pages.dev`.

أو من الطرفية:

```bash
cd cloudflare
npx wrangler pages deploy . --project-name mg-wordgame
```

التطبيق بيقرأ `https://mg-wordgame.pages.dev/words.json` افتراضيًا (أو `--dart-define=WORDS_URL=...`)، ولو مفيش نت بيشتغل بالنسخة المدمجة `app/assets/words.json`.

### شكل الملف v2

```json
{
  "version": 2,
  "updated": "2026-12-24",
  "words": [
    {"w": "مدرسة", "date": "2026-12-24"},
    {"w": "جامعة"}
  ],
  "accepted": ["ساعات", "جديدة"],
  "en": {
    "words": ["APPLE", "HOUSE", "TIGER"],
    "accepted": ["ABOUT", "ALLEY"]
  }
}
```

- `words` + `accepted` = القاموس العربي (نفس صيغة v1 بالظبط، أي ملف قديم v1 لسه شغال والتطبيق بياخد الإنجليزي من النسخة المدمجة).
- `en.words` = إجابات إنجليزي بحروف كبيرة كلها 5 حروف، و`en.accepted` = كلمات إنجليزي مقبولة كتخمين.
- الترتيب مهم: الكلمات الشائعة/السهلة في الأول (التطبيق يقسمها لـ3 مستويات صعوبة بالترتيب: الثلث الأول سهل، التاني متوسط، التالت صعب).
- `date` اختياري على الكلمات: اللي عليها تاريخ اليوم بتوقيت UTC تبقى كلمة «تحدي اليوم».
- أي كلمة مش 5 حروف بعد التطبيع بتتجاهل تلقائيًا.

## 2) لوحة الترتيب (Cloudflare Worker + D1)

الخادم كامل في مجلد `worker/`: `index.js` + `schema.sql` + `wrangler.toml`.

### خطوات النشر مرة واحدة

```bash
# 1) من مجلد worker
cd cloudflare/worker

# 2) اعمل قاعدة D1 (الأمر بيطبع database_id — انسخه في wrangler.toml)
npx wrangler d1 create mg-wordgame-db

# 3) اعمل الجداول على القاعدة الحقيقية
npx wrangler d1 execute mg-wordgame-db --remote --file schema.sql

# 4) انشر الـWorker (لازم تسجل دخول بـ npx wrangler login)
npx wrangler deploy
```

الـWorker بيطلع على رابط شبه: `https://mg-wordgame-api.<حسابك>.workers.dev`.

### ربط التطبيق بالخادم

أغلب الظن الرابط الافتراضي في `app/lib/src/leaderboard_service.dart` هو:
`https://mg-wordgame-api.mohamed-elhon.workers.dev`

- لو رابطك مختلف، ابني التطبيق بـ:
  `flutter build apk --release --dart-define=LEADERBOARD_URL=https://<رابطك>`
- أو عدّل الرابط الافتراضي في `lib/src/leaderboard_service.dart`.

### الـAPI

- `GET /api/health` → `{"ok":true}`
- `GET /api/leaderboard?mode=classic&lang=ar&season=2026-W52&limit=20` → `{"entries":[{"name","score","updated_at"}]}`
- `POST /api/score` بالجسم:
  `{"name":"محمد","mode":"speed","lang":"ar","score":7,"season":"2026-W52","device":"<معرف الجهاز>"}`

النتيجة بتتخزن أحسن نتيجة لكل جهاز في كل نمط/لغة/موسم (أسبوع ISO)، والموسم بيتحسب في التطبيق تلقائيًا.

ملاحظة: لو الـWorker لسه مش منشور أو مفيش نت، اللعبة شغالة عادي ولوحة الترتيب بتقول إنها مش متاحة — مفيش أي تعطيل.
