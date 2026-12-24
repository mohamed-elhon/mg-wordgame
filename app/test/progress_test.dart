import 'package:flutter_test/flutter_test.dart';
import 'package:wordgame/src/l10n.dart';
import 'package:wordgame/src/modes.dart';
import 'package:wordgame/src/progress.dart';

void main() {
  group('levels and titles', () {
    test('xp thresholds', () {
      expect(levelForXp(0), 1);
      expect(levelForXp(99), 1);
      expect(levelForXp(100), 2);
      expect(levelForXp(299), 2);
      expect(levelForXp(300), 3);
      expect(xpForNextLevel(1), 100);
      expect(xpForNextLevel(2), 200);
      expect(xpIntoLevel(150), 50);
      expect(xpIntoLevel(0), 0);
    });

    test('titles in both languages', () {
      expect(titleForLevel(1, AppLanguage.ar), 'مبتدئ');
      expect(titleForLevel(4, AppLanguage.ar), 'لاعب');
      expect(titleForLevel(7, AppLanguage.en), 'Pro');
      expect(titleForLevel(12, AppLanguage.en), 'Expert');
      expect(titleForLevel(20, AppLanguage.ar), 'أسطورة');
    });
  });

  group('applyRound', () {
    test('first classic win grants xp, streak and achievement', () {
      final update = applyRound(
        progress: PlayerProgress.empty(),
        mode: GameMode.classic,
        won: true,
        score: 0,
        attempts: 3,
        date: DateTime(2026, 12, 24),
      );
      expect(update.newAchievements.contains('first_win'), isTrue);
      expect(update.progress.streak, 1);
      expect(update.progress.totalWins, 1);
      expect(update.progress.wordsSolved, 1);
      expect(update.xpGained, 60);
      expect(update.progress.xp, 60);
      expect(update.oldLevel, 1);
    });

    test('streak continues next day and resets after a gap', () {
      final day1 = applyRound(
        progress: PlayerProgress.empty(),
        mode: GameMode.classic,
        won: true,
        score: 0,
        attempts: 6,
        date: DateTime(2026, 12, 24),
      );
      final day2 = applyRound(
        progress: day1.progress,
        mode: GameMode.classic,
        won: true,
        score: 0,
        attempts: 6,
        date: DateTime(2026, 12, 25),
      );
      expect(day2.progress.streak, 2);
      final day4 = applyRound(
        progress: day2.progress,
        mode: GameMode.classic,
        won: true,
        score: 0,
        attempts: 6,
        date: DateTime(2026, 12, 27),
      );
      expect(day4.progress.streak, 1);
    });

    test('same day win does not inflate streak', () {
      final first = applyRound(
        progress: PlayerProgress.empty(),
        mode: GameMode.classic,
        won: true,
        score: 0,
        attempts: 5,
        date: DateTime(2026, 12, 24, 10),
      );
      final second = applyRound(
        progress: first.progress,
        mode: GameMode.classic,
        won: true,
        score: 0,
        attempts: 5,
        date: DateTime(2026, 12, 24, 22),
      );
      expect(second.progress.streak, 1);
      expect(second.newAchievements, isEmpty);
    });

    test('endless score counts words and unlocks endless_5', () {
      final update = applyRound(
        progress: PlayerProgress.empty(),
        mode: GameMode.endless,
        won: true,
        score: 5,
        attempts: 0,
        date: DateTime(2026, 12, 24),
      );
      expect(update.progress.wordsSolved, 5);
      expect(update.newAchievements.contains('endless_5'), isTrue);
      expect(update.newAchievements.contains('first_win'), isTrue);
    });

    test('speed 10 unlock', () {
      final update = applyRound(
        progress: PlayerProgress.empty(),
        mode: GameMode.speed,
        won: true,
        score: 12,
        attempts: 0,
        date: DateTime(2026, 12, 24),
      );
      expect(update.newAchievements.contains('speed_10'), isTrue);
    });

    test('daily streak tracked separately', () {
      final d1 = applyRound(
        progress: PlayerProgress.empty(),
        mode: GameMode.daily,
        won: true,
        score: 0,
        attempts: 4,
        date: DateTime(2026, 12, 24),
      );
      expect(d1.progress.dailyStreak, 1);
      final d2 = applyRound(
        progress: d1.progress,
        mode: GameMode.daily,
        won: true,
        score: 0,
        attempts: 4,
        date: DateTime(2026, 12, 25),
      );
      expect(d2.progress.dailyStreak, 2);
    });

    test('expert win unlocks achievement and xp', () {
      final update = applyRound(
        progress: PlayerProgress.empty(),
        mode: GameMode.expert,
        won: true,
        score: 0,
        attempts: 2,
        date: DateTime(2026, 12, 24),
      );
      expect(update.newAchievements.contains('expert_win'), isTrue);
      expect(update.xpGained, 115);
    });
  });
}
