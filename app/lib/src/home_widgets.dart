import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'l10n.dart';
import 'modes.dart';
import 'progress.dart';
import 'theme.dart';

/// شعار اللعبة "Kalimat | كلمات".
class AppLogo extends StatelessWidget {
  final AppPalette palette;
  final double fontSize;

  const AppLogo({super.key, required this.palette, this.fontSize = 24});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Kalimat',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: AppColors.violet,
            height: 1.1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '|',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: fontSize * 0.8,
              fontWeight: FontWeight.w900,
              color: palette.subtitle,
            ),
          ),
        ),
        Text(
          'كلمات',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: AppColors.amber,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

/// شريط الملف الشخصي: المستوى + اللقب + السلسلة + شريط XP.
class ProfileSummaryCard extends StatelessWidget {
  final PlayerProgress progress;
  final AppStrings s;
  final AppPalette palette;

  const ProfileSummaryCard({
    super.key,
    required this.progress,
    required this.s,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final title = titleForLevel(level, AppLanguage.en);
    final into = xpIntoLevel(progress.xp);
    final need = xpForNextLevel(level);
    final frac = need <= 0 ? 0.0 : (into / need).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: palette.cardBorder),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.violet.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Text(
                  s.levelTitleLine(level, title),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: palette.dark ? Colors.white : AppColors.violet,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                progress.streak > 0 ? s.streakLine(progress.streak) : s.streakStart,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.subtitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 9,
              backgroundColor: palette.barEmpty,
              color: AppColors.mint,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                s.xpLine(into, need),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: palette.subtitle,
                ),
              ),
              const Spacer(),
              Text(
                '${progress.xp} XP',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: palette.subtitle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// تنسيق العد التنازلي بصيغة HH:MM:SS.
String formatCountdown(Duration d) {
  final total = d.isNegative ? 0 : d.inSeconds;
  final h = (total ~/ 3600).toString().padLeft(2, '0');
  final m = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
  final sec = (total % 60).toString().padLeft(2, '0');
  return '$h:$m:$sec';
}

/// بطاقة تحدي اليوم البنفسجية مع زر "العب الآن".
class DailyChallengeCard extends StatelessWidget {
  final AppStrings s;
  final AppPalette palette;
  final Duration timeLeft;
  final bool finished;
  final VoidCallback onPlay;

  const DailyChallengeCard({
    super.key,
    required this.s,
    required this.palette,
    required this.timeLeft,
    required this.finished,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppDesignTokens.dailyGradient,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.xl),
        child: Stack(
          children: [
            Positioned(
              top: -34,
              left: -24,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.dailyChallengeCardTitle,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 15,
                              color: AppColors.amber,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                finished
                                    ? s.dailyDoneShort
                                    : '${s.nextWordIn} ${formatCountdown(timeLeft)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withOpacity(0.82),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: onPlay,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.mint,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadii.md),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 20),
                          label: Text(
                            s.playNow,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(color: Colors.white.withOpacity(0.25)),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.amber,
                      size: 34,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color modeAccentColor(GameMode mode) {
  switch (mode) {
    case GameMode.classic:
      return AppColors.mint;
    case GameMode.endless:
      return AppColors.violet;
    case GameMode.speed:
      return AppColors.amber;
    case GameMode.expert:
      return AppColors.pink;
    case GameMode.zen:
      return AppColors.sky;
    case GameMode.daily:
      return AppColors.violet;
  }
}

IconData modeIcon(GameMode mode) {
  switch (mode) {
    case GameMode.daily:
      return Icons.today_rounded;
    case GameMode.classic:
      return Icons.grid_view_rounded;
    case GameMode.endless:
      return Icons.all_inclusive_rounded;
    case GameMode.speed:
      return Icons.bolt_rounded;
    case GameMode.expert:
      return Icons.psychology_rounded;
    case GameMode.zen:
      return Icons.self_improvement_rounded;
  }
}

/// بطاقة نمط لعب ملونة (Bento grid).
class ModeCard extends StatelessWidget {
  final GameMode mode;
  final AppPalette palette;
  final AppStrings s;
  final String bestText;
  final VoidCallback onTap;

  const ModeCard({
    super.key,
    required this.mode,
    required this.palette,
    required this.s,
    this.bestText = '',
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = modeAccentColor(mode);
    final dark = Color.lerp(accent, Colors.black, 0.20) ?? accent;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, dark],
            ),
            borderRadius: BorderRadius.circular(AppRadii.lg),
            boxShadow: AppShadows.tile,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                    ),
                    child: Icon(modeIcon(mode), color: Colors.white, size: 20),
                  ),
                  const Spacer(),
                  if (bestText.isNotEmpty)
                    Flexible(
                      child: Text(
                        bestText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                modeName(mode, s),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Expanded(
                child: Text(
                  modeDescription(mode, s),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.25,
                    color: Colors.white.withOpacity(0.88),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط التنقل السفلي: الرئيسية، الإحصائيات، التقويم، الملف الشخصي.
class AppBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final AppPalette palette;
  final AppStrings s;

  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.palette,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    final selected = palette.dark ? Colors.white : AppColors.violet;
    final unselected = palette.subtitle;
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelect,
      backgroundColor: palette.sheetBg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.mint.withOpacity(0.18),
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: [
        NavigationDestination(
          icon: Icon(Icons.home_outlined, color: unselected),
          selectedIcon: Icon(Icons.home_rounded, color: selected),
          label: s.navHome,
        ),
        NavigationDestination(
          icon: Icon(Icons.bar_chart_rounded, color: unselected),
          selectedIcon: Icon(Icons.bar_chart_rounded, color: selected),
          label: s.navStats,
        ),
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined, color: unselected),
          selectedIcon: Icon(Icons.calendar_month_rounded, color: selected),
          label: s.navCalendar,
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded, color: unselected),
          selectedIcon: Icon(Icons.person_rounded, color: selected),
          label: s.navProfile,
        ),
      ],
    );
  }
}
