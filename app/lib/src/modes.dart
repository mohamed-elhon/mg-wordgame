import 'l10n.dart';

enum GameMode { classic, endless, speed, expert, zen, daily }

const int kSpeedLimitSeconds = 60;

const List<GameMode> kHomeModes = [
  GameMode.daily,
  GameMode.classic,
  GameMode.endless,
  GameMode.speed,
  GameMode.expert,
  GameMode.zen,
];

class RoundRules {
  final int attempts;
  final int lockedPrefix;
  final int maxHints;
  final int minTier;
  final int maxTier;

  const RoundRules({
    required this.attempts,
    required this.lockedPrefix,
    required this.maxHints,
    this.minTier = 1,
    this.maxTier = 2,
  });
}

RoundRules rulesFor(GameMode mode, int level) {
  switch (mode) {
    case GameMode.classic:
      return const RoundRules(attempts: 6, lockedPrefix: 3, maxHints: 2, minTier: 1, maxTier: 2);
    case GameMode.daily:
      return const RoundRules(attempts: 6, lockedPrefix: 3, maxHints: 2, minTier: 1, maxTier: 3);
    case GameMode.expert:
      return const RoundRules(attempts: 4, lockedPrefix: 0, maxHints: 1, minTier: 1, maxTier: 3);
    case GameMode.zen:
      return const RoundRules(attempts: 99, lockedPrefix: 3, maxHints: 3, minTier: 1, maxTier: 2);
    case GameMode.speed:
      return RoundRules(attempts: 5, lockedPrefix: 3, maxHints: 0, minTier: 1, maxTier: level >= 3 ? 3 : 2);
    case GameMode.endless:
      if (level <= 2) {
        return const RoundRules(attempts: 5, lockedPrefix: 3, maxHints: 1, minTier: 1, maxTier: 1);
      }
      if (level <= 5) {
        return const RoundRules(attempts: 4, lockedPrefix: 2, maxHints: 1, minTier: 1, maxTier: 2);
      }
      if (level <= 8) {
        return const RoundRules(attempts: 4, lockedPrefix: 1, maxHints: 1, minTier: 2, maxTier: 2);
      }
      return const RoundRules(attempts: 3, lockedPrefix: 0, maxHints: 0, minTier: 2, maxTier: 3);
  }
}

bool isMultiWord(GameMode mode) =>
    mode == GameMode.endless || mode == GameMode.speed || mode == GameMode.zen;

bool isSingleWord(GameMode mode) => !isMultiWord(mode);

bool hasHighScore(GameMode mode) => mode != GameMode.daily;

/// في كلاسيك وخبير الرقم القياسي أقل محاولات (الأقل أحسن)، والباقي الأعلى أحسن.
bool bestLowerIsBetter(GameMode mode) =>
    mode == GameMode.classic || mode == GameMode.expert;

/// الأنماط اللي بتتنافس على لوحة الترتيب.
bool submitsToLeaderboard(GameMode mode) =>
    mode == GameMode.classic ||
    mode == GameMode.endless ||
    mode == GameMode.speed ||
    mode == GameMode.expert;

int? timeLimitFor(GameMode mode) =>
    mode == GameMode.speed ? kSpeedLimitSeconds : null;

/// الرقم اللي يتسجل على لوحة الترتيب (الأعلى أحسن، صفر = مفيش حاجة تتسجل).
int leaderboardScoreFor(GameMode mode, {required bool won, required int score, required int attempts}) {
  switch (mode) {
    case GameMode.classic:
      return won ? 10 - attempts.clamp(1, 6).toInt() : 0;
    case GameMode.expert:
      return won ? 12 - attempts.clamp(1, 4).toInt() : 0;
    case GameMode.endless:
      return score;
    case GameMode.speed:
      return score;
    case GameMode.zen:
    case GameMode.daily:
      return 0;
  }
}

GameMode modeFromName(String? name) {
  switch (name) {
    case 'endless':
      return GameMode.endless;
    case 'speed':
      return GameMode.speed;
    case 'expert':
      return GameMode.expert;
    case 'zen':
      return GameMode.zen;
    case 'daily':
      return GameMode.daily;
    case 'classic':
    default:
      return GameMode.classic;
  }
}

String modeName(GameMode mode, AppStrings s) {
  switch (mode) {
    case GameMode.classic:
      return s.modeClassic;
    case GameMode.endless:
      return s.modeEndless;
    case GameMode.speed:
      return s.modeSpeed;
    case GameMode.expert:
      return s.modeExpert;
    case GameMode.zen:
      return s.modeZen;
    case GameMode.daily:
      return s.modeDaily;
  }
}

String modeDescription(GameMode mode, AppStrings s) {
  switch (mode) {
    case GameMode.classic:
      return s.descClassic;
    case GameMode.endless:
      return s.descEndless;
    case GameMode.speed:
      return s.descSpeed;
    case GameMode.expert:
      return s.descExpert;
    case GameMode.zen:
      return s.descZen;
    case GameMode.daily:
      return s.descDaily;
  }
}
