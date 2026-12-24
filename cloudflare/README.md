# نشر ملف الكلمات على Cloudflare Pages

المجلد ده هو محتوى موقع Pages بالكامل (`words.json` + `_headers`).

## طريقة 1: من لوحة Cloudflare (بدون أوامر)

1. Cloudflare Dashboard ← Workers & Pages ← Create ← Pages ← Upload assets.
2. اسم المشروع: `mg-wordgame` (كده الرابط يطلع `https://mg-wordgame.pages.dev`).
3. ارفع ملفين: `words.json` و `_headers` من المجلد ده (أو ارفع المجلد كله مضغوط).
4. بعد النشر افتح `https://mg-wordgame.pages.dev/words.json` للتأكد إن الكلمات راجعة.

## طريقة 2: بـ Wrangler

```bash
cd cloudflare
npx wrangler pages deploy . --project-name mg-wordgame
```

## طريقة 3: داخل مشروع موجود (مثلاً almaster-admin)

ارفع `words.json` جوه مجلد `admin/` عندك (هيتنشر مع النشر التلقائي) واستخدم الرابط:

`https://<نطاق مشروعك>/words.json`

وبعدها ابني التطبيق بـ:

```bash
flutter build apk --release --dart-define=WORDS_URL=https://<النطاق>/words.json
```

## شكل الملف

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

- `words`: الكلمات اليومية. اللي عليها `date` (بتوقيت الجهاز، بصيغة `YYYY-MM-DD`) هي اللي بتظهر في اليوم ده؛ ولو مفيش تاريخ مطابق بيختار التطبيق من القائمة بترتيب اليوم (تقسيم على عدد الكلمات).
- `accepted`: كلمات إضافية مقبولة كمحاولة (اختياري). كل الكلمات لازم تكون 5 حروف بالكتابة العادية.
- بعد أي تعديل على `words.json` في الريبو، انسخه على Cloudflare (ارفع `cloudflare/words.json` بعد ما تعدّل النسختين).

## ملاحظة تلقائية (اختياري)

لو عايز النشر يحصل لوحده مع كل تعديل، شغّل من جذر الريبو:

```bash
npx wrangler pages deploy cloudflare --project-name mg-wordgame
```
أو اربط الريبو بمشروع Pages (Build command: فاضية، Output directory: `cloudflare`).
