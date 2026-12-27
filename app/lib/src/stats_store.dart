import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_logic.dart';
import 'l10n.dart';
import 'modes.dart';
import 'progress.dart';

class GameStats {
  final int played;
  final int wins;
  final int currentStreak;
  final int maxStreak;
  final List<int> distribution;
  final String? lastWinDay;

  const GameStats({
    required this.played,
    required this.wins,
    required this.currentStreak,
    required this.maxStreak,
    required this.distribution,
    this.lastWinDay,
  });

  factory GameStats.empty() => const GameStats(
        played: 0,
        wins: 0,
        currentStreak: 0,
        maxStreak: 0,
        distribution: [0, 0, 0, 0, 0, 0],
        lastWinDay: null,
      );
}

class RoundRecord {
  final ProgressUpdate update;
  final int best;
  final bool newBest;

  const RoundRecord({required this.update, required this.best, required this.newBest});

  PlayerProgress get progress => update.progress;
}

class GameStore {
  static const String _themeKey = 'theme_id';
  static const String _soundKey = 'sound_on';
  static const String _hapticsKey = 'haptics_on';
  static const String _langKey = 'lang_code';
  static const String _nameKey = 'player_name';
  static const String _deviceKey = 'device_id';
  static const String _progressKey = 'progress_v1';
  static const String _statsKey = 'stats_v1';
  static const String _statsDayKey = 'stats_day';
  static const String _updateSkipKey = 'update_skipped';

  String _guessesKey(String day) => 'guesses_$day';
  String _hintsKey(String day) => 'hints_$day';
  String _bestKey(GameMode mode, AppLanguage lang) => 'best_${mode.name}_${lang.code}';
  String _recentKey(AppLanguage lang) => 'recent_${lang.code}';

  Future<String> loadThemeId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeKey) ?? 'lavender';
  }

  Future<void> saveThemeId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, id);
  }

  Future<bool> loadSoundOn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_soundKey) ?? true;
  }

  Future<void> saveSoundOn(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundKey, on);
  }

  Future<bool> loadHapticsOn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hapticsKey) ?? true;
  }

  Future<void> saveHapticsOn(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hapticsKey, on);
  }

  Future<AppLanguage> loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return languageFromCode(prefs.getString(_langKey));
  }

  Future<void> saveLanguage(AppLanguage lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, lang.code);
  }

  Future<String> loadPlayerName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_nameKey) ?? '';
  }

  Future<void> savePlayerName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name.trim());
  }

  Future<String> loadDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final rng = Random();
    final buffer = StringBuffer();
    for (var i = 0; i < 4; i++) {
      buffer.write(rng.nextInt(0x7fffffff).toRadixString(16).padLeft(8, '0'));
    }
    final id = buffer.toString();
    await prefs.setString(_deviceKey, id);
    return id;
  }

  Future<List<String>> loadGuesses(String day) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_guessesKey(day)) ?? const <String>[];
  }

  Future<void> saveGuesses(String day, List<String> guesses) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_guessesKey(day), guesses);
  }

  Future<int> loadHints(String day) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_hintsKey(day)) ?? 0;
  }

  Future<void> saveHints(String day, int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hintsKey(day), count);
  }

  Future<String> loadSkippedUpdate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_updateSkipKey) ?? '';
  }

  Future<void> saveSkippedUpdate(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_updateSkipKey, value);
  }

  Future<int> loadBest(GameMode mode, AppLanguage lang) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_bestKey(mode, lang)) ?? 0;
  }

  Future<List<String>> loadRecentWords(AppLanguage lang) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentKey(lang)) ?? const <String>[];
  }

  Future<void> pushRecentWord(AppLanguage lang, String word) async {
    final prefs = await SharedPreferences.getInstance();
    final list = List<String>.from(prefs.getStringList(_recentKey(lang)) ?? const <String>[]);
    list.remove(word);
    list.add(word);
    while (list.length > 30) {
      list.removeAt(0);
    }
    await prefs.setStringList(_recentKey(lang), list);
  }

  Future<PlayerProgress> loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_progressKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        return PlayerProgress.fromJson(m);
      } catch (_) {
        // بيانات تالفة: نبدأ من الأول
      }
    }
    return PlayerProgress.empty();
  }

  Future<void> saveProgress(PlayerProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, jsonEncode(progress.toJson()));
  }

  /// يسجل جولة خلصت: XP، السلسلة، الإنجازات، والرقم القياسي للنمط.
  Future<RoundRecord> recordRound({
    required GameMode mode,
    required AppLanguage lang,
    required bool won,
    required int score,
    required int attempts,
    DateTime? date,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final progress = await loadProgress();
    final update = applyRound(
      progress: progress,
      mode: mode,
      won: won,
      score: score,
      attempts: attempts,
      date: date ?? DateTime.now(),
    );
    await prefs.setString(_progressKey, jsonEncode(update.progress.toJson()));

    var best = await loadBest(mode, lang);
    var newBest = false;
    if (hasHighScore(mode)) {
      final lower = bestLowerIsBetter(mode);
      final skip = lower && !won;
      if (!skip) {
        final rawValue = lower ? attempts : score;
        if (rawValue > 0) {
          final improved = best == 0 || (lower ? rawValue < best : rawValue > best);
          if (improved) {
            best = rawValue;
            newBest = true;
            await prefs.setInt(_bestKey(mode, lang), best);
          }
        }
      }
    }
    return RoundRecord(update: update, best: best, newBest: newBest);
  }

  Future<GameStats> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_statsKey);
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        final dist = <int>[];
        final rawDist = m['dist'];
        if (rawDist is List) {
          for (final item in rawDist) {
            dist.add((item as num).toInt());
          }
        }
        while (dist.length < kMaxAttempts) {
          dist.add(0);
        }
        return GameStats(
          played: (m['played'] as num?)?.toInt() ?? 0,
          wins: (m['wins'] as num?)?.toInt() ?? 0,
          currentStreak: (m['streak'] as num?)?.toInt() ?? 0,
          maxStreak: (m['max'] as num?)?.toInt() ?? 0,
          distribution: dist,
          lastWinDay: m['lastWin'] as String?,
        );
      } catch (_) {
        // إحصائيات تالفة: نبدأ من الأول
      }
    }
    return GameStats.empty();
  }

  /// يسجل نتيجة اليوم مرة واحدة بس ويرجع الإحصائيات المحدثة.
  Future<GameStats> recordFinished(String day, {required bool won, required int attempts}) async {
    final prefs = await SharedPreferences.getInstance();
    var stats = await loadStats();
    if (prefs.getString(_statsDayKey) == day) return stats;

    final dist = List<int>.from(stats.distribution);
    while (dist.length < kMaxAttempts) {
      dist.add(0);
    }
    var streak = stats.currentStreak;
    var maxStreak = stats.maxStreak;
    var lastWin = stats.lastWinDay;

    if (won) {
      streak = lastWin == previousDayKey(day) ? streak + 1 : 1;
      if (streak > maxStreak) maxStreak = streak;
      lastWin = day;
      final idx = (attempts - 1).clamp(0, kMaxAttempts - 1).toInt();
      dist[idx] = dist[idx] + 1;
    } else {
      streak = 0;
    }

    stats = GameStats(
      played: stats.played + 1,
      wins: stats.wins + (won ? 1 : 0),
      currentStreak: streak,
      maxStreak: maxStreak,
      distribution: dist,
      lastWinDay: lastWin,
    );

    await prefs.setString(
      _statsKey,
      jsonEncode({
        'played': stats.played,
        'wins': stats.wins,
        'streak': stats.currentStreak,
        'max': stats.maxStreak,
        'dist': stats.distribution,
        'lastWin': stats.lastWinDay,
      }),
    );
    await prefs.setString(_statsDayKey, day);
    return stats;
  }
}
