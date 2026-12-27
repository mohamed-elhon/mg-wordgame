import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'game_logic.dart';
import 'l10n.dart';
import 'theme.dart';

/// تنسيق الوقت بصيغة MM:SS، أو شرطة لو مش معروف.
String formatElapsed(int? seconds) {
  if (seconds == null || seconds < 0) return '—';
  final m = (seconds ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// شاشة النتيجة بعد الفوز أو الخسارة (كونفيتي + بطاقة الكلمة + شبكة الأداء + الإحصائيات).
class ResultScreen extends StatelessWidget {
  final bool won;
  final bool isSingleWord;
  final String modeTitle;
  final String answer;
  final String? translation;
  final List<String> guesses;
  final List<List<LetterStatus>> guessStatuses;
  final int attemptsUsed;
  final int maxAttempts;
  final int? elapsedSeconds;
  final int xpGained;
  final int score;
  final int best;
  final String bestLabel;
  final List<String> newAchievements;
  final AppPalette palette;
  final AppStrings s;
  final VoidCallback onNext;
  final VoidCallback onShare;

  const ResultScreen({
    super.key,
    required this.won,
    required this.isSingleWord,
    required this.modeTitle,
    required this.answer,
    this.translation,
    this.guesses = const <String>[],
    this.guessStatuses = const <List<LetterStatus>>[],
    required this.attemptsUsed,
    required this.maxAttempts,
    this.elapsedSeconds,
    required this.xpGained,
    this.score = 0,
    this.best = 0,
    this.bestLabel = '',
    this.newAchievements = const <String>[],
    required this.palette,
    required this.s,
    required this.onNext,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final title = won
        ? s.congrats
        : (modeTitle == s.modeSpeed ? s.timeUp : s.resultLoseTitle);
    return Stack(
      children: [
        if (won)
          const Positioned.fill(
            child: IgnorePointer(child: ConfettiBurst()),
          ),
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: palette.title,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                key: const ValueKey('result_card'),
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  border: Border.all(color: palette.cardBorder),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  children: [
                    if (isSingleWord) ...[
                      Text(
                        s.correctWordLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: palette.subtitle,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        answer,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: palette.title,
                        ),
                      ),
                      if (translation != null && translation!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          s.lang == AppLanguage.ar
                              ? translation!.toUpperCase()
                              : translation!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: palette.subtitle,
                          ),
                        ),
                      ],
                    ] else ...[
                      Text(
                        modeTitle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: palette.subtitle,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.scoreLine(score),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: palette.title,
                        ),
                      ),
                      if (best > 0 && bestLabel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '$bestLabel: $best',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: palette.subtitle,
                          ),
                        ),
                      ],
                    ],
                    if (guessStatuses.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _PerformanceGrid(
                        guesses: guesses,
                        statuses: guessStatuses,
                        palette: palette,
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _StatBox(
                            palette: palette,
                            label: s.statAttempt,
                            value: isSingleWord
                                ? '$attemptsUsed/$maxAttempts'
                                : '$score',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StatBox(
                            palette: palette,
                            label: s.statTime,
                            value: formatElapsed(elapsedSeconds),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StatBox(
                            palette: palette,
                            label: s.statXp,
                            value: '+$xpGained XP',
                            highlight: true,
                          ),
                        ),
                      ],
                    ),
                    if (newAchievements.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Text(
                          '🏆 ${s.unlockedAchievement} ${newAchievements.join(' · ')}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mint,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                  ),
                  child: Text(
                    s.nextButton,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onShare,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.title,
                    side: BorderSide(color: palette.cardBorder, width: 1.5),
                    minimumSize: const Size(0, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                  ),
                  child: Text(
                    s.shareResultButton,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PerformanceGrid extends StatelessWidget {
  final List<String> guesses;
  final List<List<LetterStatus>> statuses;
  final AppPalette palette;

  const _PerformanceGrid({
    required this.guesses,
    required this.statuses,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('result_grid'),
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < statuses.length; r++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var c = 0; c < statuses[r].length; c++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: _MiniResultTile(
                      letter: (r < guesses.length && c < guesses[r].length)
                          ? guesses[r][c]
                          : '',
                      status: statuses[r][c],
                      palette: palette,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MiniResultTile extends StatelessWidget {
  final String letter;
  final LetterStatus status;
  final AppPalette palette;

  const _MiniResultTile({
    required this.letter,
    required this.status,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case LetterStatus.correct:
        bg = AppColors.mint;
        fg = Colors.white;
        break;
      case LetterStatus.present:
        bg = AppColors.amber;
        fg = Colors.white;
        break;
      case LetterStatus.absent:
        bg = palette.absent;
        fg = palette.absentText;
        break;
      case LetterStatus.unknown:
        bg = palette.barEmpty;
        fg = palette.subtitle;
        break;
    }
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: fg,
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final String value;
  final bool highlight;

  const _StatBox({
    required this.palette,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: highlight ? AppColors.mint.withOpacity(0.12) : palette.panel,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: highlight ? AppColors.mint : palette.title,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: palette.subtitle,
            ),
          ),
        ],
      ),
    );
  }
}

/// قصاصات الكونفيتي المتحركة عند الفوز.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: _ConfettiPainter(progress: _controller.value),
          size: Size.infinite,
        );
      },
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;

  _ConfettiPainter({required this.progress});

  static const List<Color> _colors = [
    AppColors.mint,
    AppColors.amber,
    AppColors.violet,
    AppColors.sky,
    AppColors.pink,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final rng = math.Random(11);
    final t = Curves.easeOut.transform(progress);
    final fade = (1 - progress).clamp(0.0, 1.0).toDouble();
    for (var i = 0; i < 44; i++) {
      final x0 = rng.nextDouble() * size.width;
      final spread = (rng.nextDouble() - 0.5) * 160 * t;
      final fall = -40 + 260 * progress + rng.nextDouble() * 120 * progress;
      final dx = x0 + spread;
      final dy = size.height * 0.12 + fall;
      final w = 5 + rng.nextDouble() * 6;
      final h = 8 + rng.nextDouble() * 8;
      final angle = rng.nextDouble() * math.pi * 2 + progress * 6;
      final paint = Paint()
        ..color = _colors[i % _colors.length].withOpacity(0.85 * fade);
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
