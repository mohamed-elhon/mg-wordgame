import 'game_logic.dart';
import 'l10n.dart';
import 'modes.dart';

class AchievementDef {
  final String id;
  final int xp;
  const AchievementDef(this.id, this.xp);
}

const List<AchievementDef> kAchievements = [
  AchievementDef('first_win', 20),
  AchievementDef('streak_3', 40),
  AchievementDef('streak_7', 80),
  AchievementDef('speed_10', 50),
  AchievementDef('endless_5', 50),
  AchievementDef('expert_win', 40),
  AchievementDef('level_5', 60),
  AchievementDef('daily_5', 60),
  AchievementDef('zen_5', 30),
  AchievementDef('words_100', 100),
];

int achievementXp(String id) {
  for (final a in kAchievements) {
    if (a.id == id) return a.xp;
  }
  return 0;
}

String achievementTitle(String id, AppLanguage lang) {
  final ar = lang == AppLanguage.ar;
  switch (id) {
    case 'first_win':
      return ar ? 'أول فوز' : 'First win';
    case 'streak_3':
      return ar ? 'سلسلة 3 أيام' : '3-day streak';
    case 'streak_7':
      return ar ? 'سلسلة 7 أيام' : '7-day streak';
    case 'speed_10':
      return ar ? 'صاروخ السرعة' : 'Speed demon';
    case 'endless_5':
      return ar ? 'بلا توقف' : 'Unstoppable';
    case 'expert_win':
      return ar ? 'خبير حقيقي' : 'True expert';
    case 'level_5':
      return ar ? 'المستوى 5' : 'Level 5';
    case 'daily_5':
      return ar ? 'مواظب يومي' : 'Daily regular';
    case 'zen_5':
      return ar ? 'سلام داخلي' : 'Inner peace';
    case 'words_100':
      return ar ? '100 كلمة' : '100 words';
    default:
      return id;
  }
}

String achievementDesc(String id, AppLanguage lang) {
  final ar = lang == AppLanguage.ar;
  switch (id) {
    case 'first_win':
      return ar ? 'اكسب أول جولة ليك' : 'Win your first round';
    case 'streak_3':
      return ar ? 'العب واكسب 3 أيام ورا بعض' : 'Win 3 days in a row';
    case 'streak_7':
      return ar ? 'سلسلة 7 أيام متواصلة' : 'Win 7 days in a row';
    case 'speed_10':
      return ar ? 'حل 10 كلمات في جولة سرعة' : 'Solve 10 words in Speed';
    case 'endless_5':
      return ar ? 'حل 5 كلمات متتالية في بلا نهاية' : 'Solve 5 words in a row in Endless';
    case 'expert_win':
      return ar ? 'اكسب جولة في نمط الخبير' : 'Win a round in Expert';
    case 'level_5':
      return ar ? 'اوصل للمستوى 5' : 'Reach level 5';
    case 'daily_5':
      return ar ? 'حل تحدي اليوم 5 أيام' : 'Solve the daily challenge 5 days';
    case 'zen_5':
      return ar ? 'حل 5 كلمات في جولة هادئة' : 'Solve 5 words in Zen';
    case 'words_100':
      return ar ? 'حل 100 كلمة إجمالًا' : 'Solve 100 words in total';
    default:
      return '';
  }
}

int levelForXp(int xp) {
  var level = 1;
  var remaining = xp < 0 ? 0 : xp;
  var need = 100;
  while (remaining >= need) {
    remaining -= need;
    level++;
    need = 100 * level;
  }
  return level;
}

int xpIntoLevel(int xp) {
  var remaining = xp < 0 ? 0 : xp;
  var level = 1;
  var need = 100;
  while (remaining >= need) {
    remaining -= need;
    level++;
    need = 100 * level;
  }
  return remaining;
}

int xpForNextLevel(int level) => 100 * level;

String titleForLevel(int level, AppLanguage lang) {
  final ar = lang == AppLanguage.ar;
  if (level >= 15) return ar ? 'أسطورة' : 'Legend';
  if (level >= 10) return ar ? 'خبير' : 'Expert';
  if (level >= 6) return ar ? 'محترف' : 'Pro';
  if (level >= 3) return ar ? 'لاعب' : 'Player';
  return ar ? 'مبتدئ' : 'Rookie';
}

class PlayerProgress {
  final int xp;
  final String? lastWinDay;
  final int streak;
  final int totalGames;
  final int totalWins;
  final int wordsSolved;
  final Set<String> achievements;
  final int dailyStreak;
  final String? lastDailyDay;

  const PlayerProgress({
    required this.xp,
    required this.lastWinDay,
    required this.streak,
    required this.totalGames,
    required this.totalWins,
    required this.wordsSolved,
    required this.achievements,
    required this.dailyStreak,
    required this.lastDailyDay,
  });

  factory PlayerProgress.empty() => const PlayerProgress(
        xp: 0,
        lastWinDay: null,
        streak: 0,
        totalGames: 0,
        totalWins: 0,
        wordsSolved: 0,
        achievements: <String>{},
        dailyStreak: 0,
        lastDailyDay: null,
      );

  int get level => levelForXp(xp);

  Map<String, dynamic> toJson() => {
        'xp': xp,
        'lastWinDay': lastWinDay,
        'streak': streak,
        'totalGames': totalGames,
        'totalWins': totalWins,
        'wordsSolved': wordsSolved,
        'achievements': achievements.toList(),
        'dailyStreak': dailyStreak,
        'lastDailyDay': lastDailyDay,
      };

  factory PlayerProgress.fromJson(Map<String, dynamic> m) {
    final ach = <String>{};
    final rawAch = m['achievements'];
    if (rawAch is List) {
      for (final item in rawAch) {
        ach.add(item.toString());
      }
    }
    return PlayerProgress(
      xp: (m['xp'] as num?)?.toInt() ?? 0,
      lastWinDay: m['lastWinDay'] as String?,
      streak: (m['streak'] as num?)?.toInt() ?? 0,
      totalGames: (m['totalGames'] as num?)?.toInt() ?? 0,
      totalWins: (m['totalWins'] as num?)?.toInt() ?? 0,
      wordsSolved: (m['wordsSolved'] as num?)?.toInt() ?? 0,
      achievements: ach,
      dailyStreak: (m['dailyStreak'] as num?)?.toInt() ?? 0,
      lastDailyDay: m['lastDailyDay'] as String?,
    );
  }
}

class ProgressUpdate {
  final PlayerProgress progress;
  final List<String> newAchievements;
  final int xpGained;
  final int oldLevel;
  final int newLevel;

  const ProgressUpdate({
    required this.progress,
    required this.newAchievements,
    required this.xpGained,
    required this.oldLevel,
    required this.newLevel,
  });
}

int baseXpForRound(GameMode mode, {required bool won, required int score, required int attempts}) {
  switch (mode) {
    case GameMode.classic:
      return won ? 25 + (kMaxAttempts - attempts).clamp(0, 5).toInt() * 5 : 5;
    case GameMode.daily:
      return won ? 30 : 5;
    case GameMode.expert:
      return won ? 45 + (4 - attempts).clamp(0, 3).toInt() * 5 : 8;
    case GameMode.endless:
      return 10 + score * 10;
    case GameMode.speed:
      return 5 + score * 5;
    case GameMode.zen:
      return 5 + score * 5;
  }
}

ProgressUpdate applyRound({
  required PlayerProgress progress,
  required GameMode mode,
  required bool won,
  required int score,
  required int attempts,
  required DateTime date,
}) {
  final day = dateKey(DateTime(date.year, date.month, date.day));
  final oldLevel = progress.level;

  var streak = progress.streak;
  var lastWin = progress.lastWinDay;
  if (won && lastWin != day) {
    streak = (lastWin != null && lastWin == previousDayKey(day)) ? streak + 1 : 1;
    lastWin = day;
  }

  var dailyStreak = progress.dailyStreak;
  var lastDaily = progress.lastDailyDay;
  if (mode == GameMode.daily && won && lastDaily != day) {
    dailyStreak =
        (lastDaily != null && lastDaily == previousDayKey(day)) ? dailyStreak + 1 : 1;
    lastDaily = day;
  }

  final gainedWords = isMultiWord(mode) ? score : (won ? 1 : 0);
  final wordsSolved = progress.wordsSolved + gainedWords;
  final totalGames = progress.totalGames + 1;
  final totalWins = progress.totalWins + (won ? 1 : 0);

  var xpGained = baseXpForRound(mode, won: won, score: score, attempts: attempts);
  var xp = progress.xp + xpGained;

  final achievements = <String>{...progress.achievements};
  final newAchievements = <String>[];

  void check(String id, bool condition) {
    if (condition && !achievements.contains(id)) {
      achievements.add(id);
      newAchievements.add(id);
    }
  }

  check('first_win', totalWins >= 1);
  check('streak_3', streak >= 3);
  check('streak_7', streak >= 7);
  check('speed_10', mode == GameMode.speed && score >= 10);
  check('endless_5', mode == GameMode.endless && score >= 5);
  check('expert_win', mode == GameMode.expert && won);
  check('level_5', levelForXp(xp) >= 5);
  check('daily_5', dailyStreak >= 5);
  check('zen_5', mode == GameMode.zen && score >= 5);
  check('words_100', wordsSolved >= 100);

  for (final id in newAchievements) {
    xpGained += achievementXp(id);
  }
  xp = progress.xp + xpGained;

  final updated = PlayerProgress(
    xp: xp,
    lastWinDay: lastWin,
    streak: streak,
    totalGames: totalGames,
    totalWins: totalWins,
    wordsSolved: wordsSolved,
    achievements: achievements,
    dailyStreak: dailyStreak,
    lastDailyDay: lastDaily,
  );

  return ProgressUpdate(
    progress: updated,
    newAchievements: newAchievements,
    xpGained: xpGained,
    oldLevel: oldLevel,
    newLevel: updated.level,
  );
}
