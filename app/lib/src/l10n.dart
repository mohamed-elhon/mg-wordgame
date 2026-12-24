import 'package:flutter/material.dart';

enum AppLanguage { ar, en }

extension AppLanguageX on AppLanguage {
  String get code => this == AppLanguage.ar ? 'ar' : 'en';

  TextDirection get direction =>
      this == AppLanguage.ar ? TextDirection.rtl : TextDirection.ltr;

  String get otherCode => this == AppLanguage.ar ? 'en' : 'ar';
}

AppLanguage languageFromCode(String? code) =>
    code == 'en' ? AppLanguage.en : AppLanguage.ar;

/// كل نصوص الواجهة بالعربي والإنجليزي.
class AppStrings {
  final AppLanguage lang;
  const AppStrings(this.lang);

  bool get isAr => lang == AppLanguage.ar;

  String pick(String ar, String en) => isAr ? ar : en;

  // عام
  String get tagline => pick('لغز كلمات عربي وإنجليزي', 'Arabic & English word puzzle');
  String get settings => pick('الإعدادات', 'Settings');
  String get stats => pick('الإحصائيات', 'Statistics');
  String get help => pick('طريقة اللعب', 'How to play');
  String get aboutDesigner => pick('عن المصمم', 'About the designer');
  String get achievements => pick('الإنجازات', 'Achievements');
  String get leaderboard => pick('لوحة الترتيب', 'Leaderboard');
  String get theme => pick('الثيم', 'Theme');
  String get sound => pick('الأصوات', 'Sounds');
  String get soundOnSub => pick('نقرة الحرف + صح/غلط + فوز/خسارة', 'Key tap + correct/wrong + win/lose');
  String get soundOffSub => pick('الصوت مقفول', 'Sound is off');
  String get haptics => pick('الاهتزاز', 'Haptics');
  String get hapticsOnSub => pick('اهتزاز خفيف مع الحروف والنتيجة', 'Light vibration on keys and results');
  String get hapticsOffSub => pick('الاهتزاز مقفول', 'Haptics are off');
  String get language => pick('اللغة', 'Language');
  String get arabicLabel => 'العربية';
  String get englishLabel => 'English';
  String get checkUpdates => pick('التحقق من التحديثات', 'Check for updates');
  String get done => pick('تمام', 'Done');
  String get back => pick('رجوع', 'Back');
  String get playerName => pick('اسم اللاعب', 'Player name');
  String get playerNameHint => pick('اكتب اسمك على لوحة الترتيب', 'Your leaderboard name');
  String get save => pick('حفظ', 'Save');
  String get cancel => pick('إلغاء', 'Cancel');

  // الأنماط
  String get modeDaily => pick('تحدي اليوم', 'Daily');
  String get modeClassic => pick('كلاسيك', 'Classic');
  String get modeEndless => pick('بلا نهاية', 'Endless');
  String get modeSpeed => pick('سرعة', 'Speed');
  String get modeExpert => pick('خبير', 'Expert');
  String get modeZen => pick('هادئ', 'Zen');

  String get descDaily => pick('كلمة واحدة لكل يوم (UTC)', 'One word per day (UTC)');
  String get descClassic => pick('5 حروف · 6 محاولات · أول 3 مثبتة', '5 letters · 6 attempts · 3 locked');
  String get descEndless => pick('سلسلة بلا حدود والصعوبة تزيد', 'Unlimited streak, rising difficulty');
  String get descSpeed => pick('60 ثانية · أكبر عدد كلمات', '60 seconds · most words');
  String get descExpert => pick('بدون حروف مثبتة · 4 محاولات', 'No locked letters · 4 attempts');
  String get descZen => pick('بدون خسارة أو مؤقت', 'No losing, no timer');

  // النتائج والرقم القياسي
  String get best => pick('أفضل', 'Best');
  String get bestAttempts => pick('أقل محاولات', 'Fewest attempts');
  String get bestWords => pick('أفضل سلسلة', 'Best streaker');
  String get bestSpeed => pick('أعلى نتيجة', 'Top score');
  String get bestZen => pick('أكثر كلمات', 'Most words');
  String get noBest => pick('لسه مفيش نتيجة', 'No score yet');
  String get bestNone => '—';

  String get dailyDone => pick('خلصت تحدي اليوم — كلمة جديدة بكرة (UTC)', 'Today\'s challenge is done — new word tomorrow (UTC)');
  String get dailyNew => pick('لسه ما لعبتش تحدي اليوم', 'Today\'s challenge is waiting');

  // اللعب
  String attemptOf(int n, int max) => pick('محاولة $n من $max', 'Guess $n of $max');
  String levelLine(int level) => pick('المستوى $level', 'Level $level');
  String wordsLine(int n) => pick('كلمات: $n', 'Words: $n');
  String secondsLine(int s) => pick('⏱ $s ث', '⏱ ${s}s');
  String get typeMore => pick('كمّل الحروف الفاضية', 'Fill the empty letters');
  String get needFive => pick('الكلمة لازم 5 حروف', 'The word needs 5 letters');
  String get allLocked => pick('الكلمة مثبتة كلها، اضغط إدخال', 'All letters are revealed, press Enter');
  String get hintLimit => pick('مفيش تلميحات أكتر في النمط ده', 'No more hints in this mode');
  String hintLocked(int n) => pick('اتثبّت الحرف رقم $n 💡', 'Letter $n revealed 💡');
  String get hintButton => pick('تلميح 💡', 'Hint 💡');
  String get enterButton => pick('إدخال', 'Enter');
  String get correctNext => pick('صح! ✅', 'Correct! ✅');
  String get skippedWord => pick('عدّينا الكلمة', 'Skipping the word');
  String get revealAnswer => pick('أظهر الحل', 'Reveal answer');
  String get newRound => pick('جولة جديدة', 'New round');
  String get shareResult => pick('شارك النتيجة', 'Share result');
  String get shareCard => pick('شارك بطاقة الإنجاز', 'Share achievement card');
  String get shareCardGeneric => pick('مشاركة كبطاقة', 'Share as card');
  String get resultWin => pick('برافو! 🎉', 'Bravo! 🎉');
  String get resultLose => pick('خيرها في غيرها', 'Better luck next time');
  String get timeUp => pick('انتهى الوقت ⏰', 'Time\'s up ⏰');
  String get wordWas => pick('الكلمة كانت', 'The word was');
  String solvedIn(int n, int max) => pick('خمّنتها في $n من $max محاولات', 'Solved in $n of $max attempts');
  String attemptsOver(int max) => pick('المحاولات خلصت — جرّب جولة جديدة', 'Out of attempts — start a new round');
  String scoreLine(int n) => pick('نتيجتك: $n', 'Your score: $n');
  String get sessionSummary => pick('خلصت الجولة', 'Session finished');
  String get unlockedAchievement => pick('إنجاز جديد!', 'Achievement unlocked!');
  String get noAchievementYet => pick('لسه مفيش إنجازات — العب أول جولة', 'No achievements yet — play a round');

  // XP والألقاب
  String xpLine(int xp, int need) => pick('$xp / $need XP', '$xp / $need XP');
  String streakLine(int n) => isAr
      ? (n == 1 ? '🔥 سلسلة يوم واحد' : '🔥 سلسلة $n أيام')
      : '🔥 $n day streak';
  String get streakShort => pick('سلسلة', 'Streak');

  // الإحصائيات
  String get statPlayed => pick('لعبت', 'Played');
  String get statWinPct => pick('فوز', 'Win %');
  String get statStreak => pick('سلسلة', 'Streak');
  String get statMaxStreak => pick('أطول سلسلة', 'Best streak');
  String get distribution => pick('توزيع المحاولات', 'Guess distribution');
  String get statsTitle => pick('إحصائياتك', 'Your stats');

  // التحديث
  String get updateChecking => pick('بتحقق من التحديثات...', 'Checking for updates...');
  String get updateTitle => pick('فيه تحديث جديد 🎉', 'New update available 🎉');
  String updateBody(String v, String current) => pick('الإصدار الجديد $v (عندك $current)', 'New version $v (you have $current)');
  String get updateLater => pick('بعدين', 'Later');
  String get updateDownload => pick('حمّل وثبّت', 'Download & install');
  String get updateOpenPage => pick('افتح صفحة التحميل', 'Open download page');
  String updateDownloading(int pct) => pick('بيحمّل التحديث... $pct%', 'Downloading update... $pct%');
  String get updateInstalling => pick('بيفتح مثبت الأندرويد...', 'Opening Android installer...');
  String get updateFailed => pick('مش عارف أحمّل التحديث دلوقتي — جرّب تاني', 'Couldn\'t download the update — try again');
  String updateLatest(String v) => pick('انت على آخر إصدار ($v)', 'You are on the latest version ($v)');
  String get updateLinkFailed => pick('مش عارف أفتح الرابط', 'Couldn\'t open the link');
  String get updatePermission => pick('فعّل إذن «تثبيت تطبيقات غير معروفة» للتطبيق وبعدين جرّب تاني', 'Allow installing unknown apps for this app, then try again');
  String get updateFileMissing => pick('ملف التحديث مش موجود، جرّب تحمّله تاني', 'Update file is missing, try downloading again');
  String get updateInstallerFailed => pick('مش عارف أفتح مثبت الأندرويد', 'Couldn\'t open the Android installer');

  // لوحة الترتيب
  String get leaderboardTitle => pick('لوحة الترتيب', 'Leaderboard');
  String get leaderboardEmpty => pick('لسه مفيش نتايج — كن الأول!', 'No scores yet — be the first!');
  String get leaderboardOffline => pick('لوحة الترتيب مش متاحة دلوقتي (محتاجة نت أو الخادم لسه مش منشور)', 'Leaderboard is unavailable right now (needs internet or the server is not deployed yet)');
  String get leaderboardRefresh => pick('تحديث', 'Refresh');
  String seasonLabel(String season) => pick('موسم $season', 'Season $season');
  String get leaderboardSubmitted => pick('اتسجلت نتيجتك على لوحة الترتيب', 'Your score was submitted to the leaderboard');
  String get leaderboardModeLabel => pick('النمط', 'Mode');

  // طريقة اللعب
  List<String> get helpLines => isAr
      ? const [
          'خمّن كلمة من 5 حروف. كل تخمين بيلوّن الحروف:',
          '🟩 الحرف في مكانه الصح',
          '🟨 الحرف موجود بس في مكان تاني',
          '⬜ الحرف مش موجود في الكلمة',
          'أول 3 حروف مثبتة في الأنماط العادية — تقدر تكتب آخر حرفين وخلاص.',
          'زر «تلميح 💡» بيثبّت الحرف اللي بعده (لكل نمط حد أقصى).',
          'كلاسيك: 6 محاولات · خبير: 4 محاولات بدون حروف مثبتة · بلا نهاية: سلسلة صعوبتها تزيد · سرعة: 60 ثانية · هادئ: بدون خسارة · تحدي اليوم: كلمة واحدة لكل يوم UTC.',
          'بعد ما تخلص جولة تقدر تبدأ جولة جديدة فورًا، والكلمات متتكررش قريب.',
        ]
      : const [
          'Guess a 5-letter word. Each guess colors the letters:',
          '🟩 Letter is in the right spot',
          '🟨 Letter is in the word but in another spot',
          '⬜ Letter is not in the word',
          'In normal modes the first 3 letters are revealed — just type the rest.',
          'The "Hint 💡" key reveals the next letter (each mode has a limit).',
          'Classic: 6 attempts · Expert: 4 attempts, no locked letters · Endless: rising streak · Speed: 60 seconds · Zen: no losing · Daily: one word per UTC day.',
          'After a round ends you can start a new one right away, and words do not repeat soon.',
        ];
}
