# خطة تنفيذ Kalimat | كلمات (مرتبطة بالملفات)

## المرحلة 1 — المنصّة الأساسية (خلصت في v0.2.0)

- إلغاء قيد الانتظار اليومي: أي نمط يقدر يبدأ جولة جديدة فورًا، وتحدي اليوم أصبح نمط اختياري بتوقيت UTC.
  الملفات: `app/lib/src/game_page.dart` (`_newSession`, `_startRound`)، `app/lib/src/modes.dart`.
- الأنماط الخمسة + اليومي: كلاسيك (5 حروف/6 محاولات/أول 3 مثبتة)، بلا نهاية (صعوبة تتدرج)، سرعة (60 ثانية)، خبير (بدون مثبت/4 محاولات)، هادئ (بدون خسارة)، تحدي اليوم (UTC).
  الملفات: `app/lib/src/modes.dart` (`GameMode`, `RoundRules`, `rulesFor`)، `game_page.dart`.
- قاموسان منفصلان عربي/إنجليزي (إجابات + مقبول كتخمين) + تطبيع عربي قياسي + ترتيب صعوبة.
  الملفات: `app/lib/src/dictionary.dart`, `app/lib/src/game_logic.dart`, `app/assets/words.json`, `cloudflare/words.json`.
- خوارزمية تقييم صح مع تكرار الحروف + تيستات حالات معقدة.
  الملفات: `game_logic.dart` (`evaluateNormalized`, `evaluateWord`), `app/test/game_logic_test.dart`.
- كيبورد RTL/LTR حسب اللغة + تحميل القواميس من Cloudflare Pages مع نسخة offline.
  الملفات: `game_logic.dart` (`keyboardRowsFor`), `dictionary.dart` (`DictionaryRepository`).
- الحفاظ على الثيمات الأربعة والأصوات والإحصائيات والتحديث الذاتي وAdMob + مفتاح اللغة.
  الملفات: `theme.dart`, `sounds.dart`, `stats_store.dart`, `update_service.dart`, `ads.dart`.

## المرحلة 2 — البروجرس (خلصت في v0.2.0)

- XP ومستويات وألقاب، سلسلة أيام، إنجازات، أرقام قياسية لكل نمط/لغة — كلها محلية على الجهاز (SharedPreferences).
  الملفات: `app/lib/src/progress.dart`, `app/lib/src/stats_store.dart` (`recordRound`, `loadProgress`), `app/lib/src/game_page.dart`, `app/lib/src/start_page.dart` (كارت المستوى وXP).
- مشاركة النتائج كنص + بطاقات إنجاز كصورة (RepaintBoundary → PNG → share).
  الملفات: `app/lib/src/social.dart` (`showAchievementCardDialog`, `_AchievementCard`), `game_logic.dart` (`buildShareText`, `buildSummaryShareText`).

## المرحلة 3 — لوحة الترتيب والمواسم (خلصت في v0.2.0 — محتاجة نشر الخادم)

- الخادم: Cloudflare Worker + D1 (بدون KV لأن الترتيب استعلام مرتب على جدول D1 البسيط).
  الملفات: `cloudflare/worker/index.js`, `cloudflare/worker/schema.sql`, `cloudflare/worker/wrangler.toml`, `cloudflare/README.md`.
- العميل: إرسال النتيجة تلقائيًا بعد نهاية الجولات التنافسية (كلاسيك/خبير/بلا نهاية/سرعة) وجلب أول 20 لكل نمط/لغة/موسم ISO أسبوعي، مع لوحة داخل التطبيق واسم لاعب.
  الملفات: `app/lib/src/leaderboard_service.dart`, `app/lib/src/social.dart` (`showLeaderboardSheet`), `stats_store.dart` (اسم اللاعب ومعرف الجهاز).
- لما يكون الخادم مش منشور: اللعبة تكمل عادي واللوحة بتقول إنها مش متاحة (بدون أخطاء).

## المرحلة 4 — التلميحات والإعدادات والإنجليزي الكامل (خلصت في v0.2.0)

- تلميحات لكل نمط بحد أقصى (تحدي/كلاسيك 2، بلا نهاية 1، خبير 1، هادئ 3، سرعة بدون تلميح).
  الملفات: `modes.dart` (`maxHints`), `game_page.dart` (`_useHint`).
- إعدادات: الثيم، الصوت، الاهتزاز، اللغة (عربي/إنجليزي فوري + RTL/LTR)، اسم اللاعب، التحديث، الإحصائيات، الإنجازات، لوحة الترتيب.
  الملفات: `app/lib/src/panels.dart` (`SettingsSheet`), `l10n.dart`, `main.dart`.
- إنجليزي كامل: قاموس إنجليزي، كيبورد لاتيني، كل نصوص الواجهة، مشاركة، لوحة ترتيب منفصلة لكل لغة.
  الملفات: `l10n.dart`, `dictionary.dart`, `game_logic.dart`, `social.dart`.

## المرحلة 5 — ما بعد v0.2.0 (مقترح)

- مزامنة الحساب بين الأجهزة (Cloudflare Worker + D1 + دخول اختياري) بدل معرف الجهاز المحلي.
- مكافآت إعلان (Rewarded Ad) لتلميح إضافي/استمرار جولة، ونموذج موافقة UMP لأوروبا.
- مواسم بجوائز وأوسمة موسمية، ولوحة ترتيب لأصدقاء/مجموعات، ومشاركة تحدي اليوم كرابط.
- لوحة تحكم بسيطة على Cloudflare لإدارة الكلمات والإبلاغات عن أسماء غير لائقة.

## خادم Cloudflare: إيه اللي محتاج سيرفر وإيه اللي محلي

| الحاجة | محلي (الجهاز) | Cloudflare |
|---|---|---|
| XP/مستويات/ألقاب/إنجازات/سلسلة | ✅ SharedPreferences | — |
| قواميس الكلمات | ✅ نسخة مدمجة offline | ✅ ملف ثابت على Pages (`words.json`) |
| تحدي اليوم (UTC) | ✅ حساب محلي من التاريخ/القائمة | اختياري لتحديث الكلمات بدون إصدار جديد |
| لوحة الترتيب + المواسم | ❌ | ✅ Worker + D1 |
| مزامنة البروجرس بين الأجهزة (مستقبلًا) | ❌ | Worker + D1 + معرف مستخدم |
