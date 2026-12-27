import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordgame/src/design_tokens.dart';
import 'package:wordgame/src/exit_confirm.dart';
import 'package:wordgame/src/game_logic.dart';
import 'package:wordgame/src/home_widgets.dart';
import 'package:wordgame/src/l10n.dart';
import 'package:wordgame/src/modes.dart';
import 'package:wordgame/src/progress.dart';
import 'package:wordgame/src/result_screen.dart';
import 'package:wordgame/src/theme.dart';
import 'package:wordgame/src/tiles.dart';

Widget wrap(Widget child, {AppPalette? palette, AppLanguage lang = AppLanguage.ar}) {
  final p = palette ?? kLavenderPalette;
  return MaterialApp(
    theme: buildAppTheme(p),
    home: Directionality(
      textDirection: lang.direction,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  group('design tokens', () {
    test('brand colors match the new palette', () {
      expect(AppColors.mint, const Color(0xFF22C593));
      expect(AppColors.amber, const Color(0xFFF59E0B));
      expect(AppColors.violet, const Color(0xFF7C3AED));
      expect(AppColors.sky, const Color(0xFF38BDF8));
      expect(AppColors.pink, const Color(0xFFEC4899));
      expect(AppColors.lavenderBg, const Color(0xFFF5F3FF));
      expect(AppDesignTokens.primary, AppColors.mint);
    });

    test('lavender is the default theme and older themes stay available', () {
      expect(kLavenderPalette.id, AppThemeId.lavender);
      expect(kLavenderPalette.dark, isFalse);
      expect(kLavenderPalette.gradientTop, AppColors.lavenderBg);
      expect(themeIdFromName(null), AppThemeId.lavender);
      expect(themeIdFromName('lavender'), AppThemeId.lavender);
      expect(themeIdFromName('violet'), AppThemeId.violet);
      expect(themeIdFromName('neon'), AppThemeId.neon);
      expect(themeIdFromName('classic'), AppThemeId.classic);
      expect(themeIdFromName('light'), AppThemeId.light);
      expect(kPalettes.length, 5);
      final ids = kPalettes.map((p) => p.id).toSet();
      expect(ids.containsAll(<AppThemeId>{
        AppThemeId.lavender,
        AppThemeId.violet,
        AppThemeId.neon,
        AppThemeId.classic,
        AppThemeId.light,
      }), isTrue);
    });

    test('theme uses Cairo and Tajawal fonts', () {
      final theme = buildAppTheme(kLavenderPalette);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Tajawal');
      expect(theme.textTheme.headlineMedium?.fontFamily, 'Cairo');
    });

    test('arabic keyboard rows follow the redesign spec', () {
      final rows = keyboardRowsFor(AppLanguage.ar);
      expect(rows.length, 3);
      expect(rows[0], ['ض', 'ص', 'ث', 'ق', 'ف', 'غ', 'ع', 'ه', 'خ', 'ح', 'ج', 'د']);
      expect(rows[1], ['ش', 'س', 'ي', 'ب', 'ل', 'ا', 'ت', 'ن', 'م', 'ك', 'ط']);
      expect(rows[2].contains('ظ'), isTrue);
      expect(rows[2].contains('!'), isFalse);
      expect(rows[2].length, 10);
      expect(keyboardRowsFor(AppLanguage.en).first, ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P']);
    });
  });

  group('home widgets', () {
    testWidgets('logo, profile bar and daily challenge card render', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var played = 0;
      final progress = PlayerProgress(
        xp: 120,
        lastWinDay: '2026-12-27',
        streak: 1,
        totalGames: 2,
        totalWins: 1,
        wordsSolved: 1,
        achievements: const <String>{},
        dailyStreak: 0,
        lastDailyDay: null,
      );
      await tester.pumpWidget(
        wrap(
          SingleChildScrollView(
            child: Column(
              children: [
                AppLogo(palette: kLavenderPalette),
                ProfileSummaryCard(
                  progress: progress,
                  s: const AppStrings(AppLanguage.ar),
                  palette: kLavenderPalette,
                ),
                DailyChallengeCard(
                  s: const AppStrings(AppLanguage.ar),
                  palette: kLavenderPalette,
                  timeLeft: const Duration(hours: 5, minutes: 24, seconds: 10),
                  finished: false,
                  onPlay: () => played++,
                ),
                SizedBox(
                  width: 200,
                  height: 126,
                  child: ModeCard(
                    mode: GameMode.classic,
                    palette: kLavenderPalette,
                    s: const AppStrings(AppLanguage.ar),
                    bestText: '',
                    onTap: _noop,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Kalimat'), findsOneWidget);
      expect(find.text('كلمات'), findsOneWidget);
      expect(find.text('LV 2 • Rookie'), findsOneWidget);
      expect(find.text('20 / 200 XP'), findsOneWidget);
      expect(find.text('🔥 سلسلة يوم واحد'), findsOneWidget);
      expect(find.text('تحدي اليوم • Daily Challenge'), findsOneWidget);
      expect(find.text('الكلمة القادمة خلال 05:24:10'), findsOneWidget);
      expect(find.text('كلاسيك'), findsOneWidget);
      expect(find.text('5 حروف • 6 محاولات'), findsOneWidget);
      await tester.tap(find.text('العب الآن'));
      expect(played, 1);
    });

    testWidgets('bottom navigation shows the four tabs', (tester) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => Align(
              alignment: Alignment.bottomCenter,
              child: AppBottomNav(
                selectedIndex: 0,
                onSelect: (_) {},
                palette: kLavenderPalette,
                s: const AppStrings(AppLanguage.ar),
              ),
            ),
          ),
        ),
      );
      expect(find.text('الرئيسية'), findsOneWidget);
      expect(find.text('الإحصائيات'), findsOneWidget);
      expect(find.text('التقويم'), findsOneWidget);
      expect(find.text('الملف الشخصي'), findsOneWidget);
    });

    testWidgets('locked letter tile shows a lock icon', (tester) async {
      await tester.pumpWidget(
        wrap(
          const LetterTile(
            letter: 'ط',
            status: LetterStatus.unknown,
            locked: true,
            size: 50,
            palette: kLavenderPalette,
          ),
        ),
      );
      expect(find.text('ط'), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    });
  });

  group('result screen', () {
    testWidgets('shows win card, translation, stats and actions', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var nextTaps = 0;
      var shareTaps = 0;
      await tester.pumpWidget(
        wrap(
          ResultScreen(
            won: true,
            isSingleWord: true,
            modeTitle: 'تحدي اليوم',
            answer: 'طائرة',
            translation: 'AIRPLANE',
            guesses: const ['طائره'],
            guessStatuses: const [
              [
                LetterStatus.correct,
                LetterStatus.correct,
                LetterStatus.correct,
                LetterStatus.correct,
                LetterStatus.correct,
              ],
            ],
            attemptsUsed: 3,
            maxAttempts: 6,
            elapsedSeconds: 74,
            xpGained: 50,
            palette: kLavenderPalette,
            s: const AppStrings(AppLanguage.ar),
            onNext: () => nextTaps++,
            onShare: () => shareTaps++,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('تهانينا! 🎉'), findsOneWidget);
      expect(find.text('طائرة'), findsOneWidget);
      expect(find.text('AIRPLANE'), findsOneWidget);
      expect(find.text('3/6'), findsOneWidget);
      expect(find.text('01:14'), findsOneWidget);
      expect(find.text('+50 XP'), findsOneWidget);
      expect(find.text('التالي ➡️'), findsOneWidget);
      expect(find.text('مشاركة النتيجة 📤'), findsOneWidget);
      await tester.tap(find.text('التالي ➡️'));
      await tester.tap(find.text('مشاركة النتيجة 📤'));
      await tester.pump();
      expect(nextTaps, 1);
      expect(shareTaps, 1);
    });

    test('formatElapsed formats m:ss', () {
      expect(formatElapsed(74), '01:14');
      expect(formatElapsed(null), '—');
    });
  });

  testWidgets('exit confirm dialog keeps playing or leaves the round', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(kLavenderPalette),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ExitGuard(
                        enabled: true,
                        strings: AppStrings(AppLanguage.ar),
                        child: Scaffold(body: Center(child: Text('game page'))),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('game page'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('متأكد إنك عايز تخرج؟'), findsOneWidget);
    await tester.tap(find.text('كمّل اللعب'));
    await tester.pumpAndSettle();
    expect(find.text('متأكد إنك عايز تخرج؟'), findsNothing);
    expect(find.text('game page'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('متأكد إنك عايز تخرج؟'), findsOneWidget);
    await tester.tap(find.text('خروج'));
    await tester.pumpAndSettle();
    expect(find.text('game page'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}

void _noop() {}
