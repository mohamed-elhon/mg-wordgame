import 'package:flutter/material.dart';

import 'design_tokens.dart';

enum AppThemeId { lavender, violet, neon, classic, light }

class AppPalette {
  final AppThemeId id;
  final String name;
  final String tagline;
  final bool dark;
  final Color gradientTop;
  final Color gradientBottom;
  final Color correct;
  final Color correctText;
  final Color present;
  final Color presentText;
  final Color absent;
  final Color absentText;
  final Color tileEmpty;
  final Color tileBorderEmpty;
  final Color tileBorderFilled;
  final Color tileText;
  final Color keyBg;
  final Color keyText;
  final Color keyAbsentBg;
  final Color keyAbsentText;
  final Color keyMutedBg;
  final Color keyMutedText;
  final Color accent;
  final Color accentText;
  final Color title;
  final Color subtitle;
  final Color icon;
  final Color panel;
  final Color card;
  final Color cardBorder;
  final Color barEmpty;
  final Color sheetBg;

  const AppPalette({
    required this.id,
    required this.name,
    required this.tagline,
    required this.dark,
    required this.gradientTop,
    required this.gradientBottom,
    required this.correct,
    required this.correctText,
    required this.present,
    required this.presentText,
    required this.absent,
    required this.absentText,
    required this.tileEmpty,
    required this.tileBorderEmpty,
    required this.tileBorderFilled,
    required this.tileText,
    required this.keyBg,
    required this.keyText,
    required this.keyAbsentBg,
    required this.keyAbsentText,
    required this.keyMutedBg,
    required this.keyMutedText,
    required this.accent,
    required this.accentText,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.panel,
    required this.card,
    required this.cardBorder,
    required this.barEmpty,
    required this.sheetBg,
  });

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [gradientTop, gradientBottom],
      );
}

/// الثيم الافتراضي الجديد: خلفية لافندر فاتحة مع ألوان الهوية.
const AppPalette kLavenderPalette = AppPalette(
  id: AppThemeId.lavender,
  name: 'لافندر',
  tagline: 'الافتراضي — لافندر فاتح بلمسة بنفسجية',
  dark: false,
  gradientTop: AppColors.lavenderBg,
  gradientBottom: Color(0xFFEDE9FE),
  correct: AppColors.mint,
  correctText: Color(0xFFFFFFFF),
  present: AppColors.amber,
  presentText: Color(0xFFFFFFFF),
  absent: AppColors.tileGrey,
  absentText: AppColors.muted,
  tileEmpty: Color(0xFFFFFFFF),
  tileBorderEmpty: AppColors.surfaceBorder,
  tileBorderFilled: Color(0xFFC4B5FD),
  tileText: AppColors.ink,
  keyBg: Color(0xFFFFFFFF),
  keyText: AppColors.ink,
  keyAbsentBg: AppColors.tileGrey,
  keyAbsentText: AppColors.muted,
  keyMutedBg: Color(0xFFEDE9FE),
  keyMutedText: AppColors.muted,
  accent: AppColors.mint,
  accentText: Color(0xFFFFFFFF),
  title: AppColors.ink,
  subtitle: AppColors.muted,
  icon: AppColors.ink,
  panel: Color(0xFFEDE9FE),
  card: Color(0xFFFFFFFF),
  cardBorder: AppColors.surfaceBorder,
  barEmpty: Color(0xFFE2DBF6),
  sheetBg: Color(0xFFFFFFFF),
);

const AppPalette kVioletPalette = AppPalette(
  id: AppThemeId.violet,
  name: 'بنفسجي',
  tagline: 'بنفسجي غامق مع مينت وأصفر',
  dark: true,
  gradientTop: Color(0xFF2B1B5A),
  gradientBottom: Color(0xFF3F2B8C),
  correct: Color(0xFF5BD6A8),
  correctText: Color(0xFF10291F),
  present: Color(0xFFFFC857),
  presentText: Color(0xFF3A2A00),
  absent: Color(0xFF5E4E96),
  absentText: Color(0xFFFFFFFF),
  tileEmpty: Color(0x1FFFFFFF),
  tileBorderEmpty: Color(0x33FFFFFF),
  tileBorderFilled: Color(0x88FFFFFF),
  tileText: Color(0xFFFFFFFF),
  keyBg: Color(0xFF4A3890),
  keyText: Color(0xFFFFFFFF),
  keyAbsentBg: Color(0xFF3E3170),
  keyAbsentText: Color(0x99FFFFFF),
  keyMutedBg: Color(0xFF3A2C78),
  keyMutedText: Color(0xFFFFFFFF),
  accent: Color(0xFF5BD6A8),
  accentText: Color(0xFF1B1433),
  title: Color(0xFFFFD166),
  subtitle: Color(0xFFD9D1F7),
  icon: Color(0xFFFFFFFF),
  panel: Color(0x26000000),
  card: Color(0x33FFFFFF),
  cardBorder: Color(0x33FFFFFF),
  barEmpty: Color(0x33FFFFFF),
  sheetBg: Color(0xFF33246E),
);

const AppPalette kNeonPalette = AppPalette(
  id: AppThemeId.neon,
  name: 'نيون',
  tagline: 'بنفسجي نيون على خلفية غامقة جداً',
  dark: true,
  gradientTop: Color(0xFF0B0720),
  gradientBottom: Color(0xFF1E0F4D),
  correct: Color(0xFF5BFFD6),
  correctText: Color(0xFF06231E),
  present: Color(0xFFFFE66D),
  presentText: Color(0xFF2E2600),
  absent: Color(0xFF4B3E7A),
  absentText: Color(0xFFB8AEE0),
  tileEmpty: Color(0x14FFFFFF),
  tileBorderEmpty: Color(0x33B98CFF),
  tileBorderFilled: Color(0xCCB98CFF),
  tileText: Color(0xFFFFFFFF),
  keyBg: Color(0xFF2A1C63),
  keyText: Color(0xFFF0E7FF),
  keyAbsentBg: Color(0xFF231A4A),
  keyAbsentText: Color(0x88FFFFFF),
  keyMutedBg: Color(0xFF1F1545),
  keyMutedText: Color(0xFFD9C8FF),
  accent: Color(0xFFB98CFF),
  accentText: Color(0xFF180A3A),
  title: Color(0xFF8CF5FF),
  subtitle: Color(0xFFB9A8EE),
  icon: Color(0xFFEADFFF),
  panel: Color(0x40000000),
  card: Color(0x2EFFFFFF),
  cardBorder: Color(0x44B98CFF),
  barEmpty: Color(0x33FFFFFF),
  sheetBg: Color(0xFF180D3F),
);

const AppPalette kClassicPalette = AppPalette(
  id: AppThemeId.classic,
  name: 'كلاسيك',
  tagline: 'رمادي وأخضر — زي اللعبة الأصلية',
  dark: true,
  gradientTop: Color(0xFF121213),
  gradientBottom: Color(0xFF232325),
  correct: Color(0xFF6AAA64),
  correctText: Color(0xFFFFFFFF),
  present: Color(0xFFC9B458),
  presentText: Color(0xFFFFFFFF),
  absent: Color(0xFF787C7E),
  absentText: Color(0xFFFFFFFF),
  tileEmpty: Color(0x00000000),
  tileBorderEmpty: Color(0xFF3A3A3C),
  tileBorderFilled: Color(0xFF565758),
  tileText: Color(0xFFFFFFFF),
  keyBg: Color(0xFF818384),
  keyText: Color(0xFFFFFFFF),
  keyAbsentBg: Color(0xFF3A3A3C),
  keyAbsentText: Color(0xFFD7DADB),
  keyMutedBg: Color(0xFF565758),
  keyMutedText: Color(0xFFFFFFFF),
  accent: Color(0xFF6AAA64),
  accentText: Color(0xFFFFFFFF),
  title: Color(0xFFFFFFFF),
  subtitle: Color(0xFFB5B5B5),
  icon: Color(0xFFFFFFFF),
  panel: Color(0x33000000),
  card: Color(0x1FFFFFFF),
  cardBorder: Color(0x33FFFFFF),
  barEmpty: Color(0x33FFFFFF),
  sheetBg: Color(0xFF1F1F21),
);

const AppPalette kLightPalette = AppPalette(
  id: AppThemeId.light,
  name: 'فاتح',
  tagline: 'خلفية فاتحة بألوان هادية',
  dark: false,
  gradientTop: Color(0xFFF7F4FF),
  gradientBottom: Color(0xFFE4DAFF),
  correct: Color(0xFF45C79B),
  correctText: Color(0xFF0E2A20),
  present: Color(0xFFF4B63F),
  presentText: Color(0xFF332300),
  absent: Color(0xFFB3A8D6),
  absentText: Color(0xFFFFFFFF),
  tileEmpty: Color(0xFFFFFFFF),
  tileBorderEmpty: Color(0xFFCFC3F0),
  tileBorderFilled: Color(0xFF2B1B5A),
  tileText: Color(0xFF2B1B5A),
  keyBg: Color(0xFFFFFFFF),
  keyText: Color(0xFF2B1B5A),
  keyAbsentBg: Color(0xFFC9BFE8),
  keyAbsentText: Color(0xFF6B5E96),
  keyMutedBg: Color(0xFFE3DAF9),
  keyMutedText: Color(0xFF2B1B5A),
  accent: Color(0xFF5BD6A8),
  accentText: Color(0xFF1B1433),
  title: Color(0xFF2B1B5A),
  subtitle: Color(0xFF584790),
  icon: Color(0xFF2B1B5A),
  panel: Color(0xB3FFFFFF),
  card: Color(0xFFFFFFFF),
  cardBorder: Color(0xFFCFC3F0),
  barEmpty: Color(0xFFCFC3F0),
  sheetBg: Color(0xFFFFFFFF),
);

const List<AppPalette> kPalettes = [
  kLavenderPalette,
  kVioletPalette,
  kNeonPalette,
  kClassicPalette,
  kLightPalette,
];

AppPalette paletteFor(AppThemeId id) {
  for (final p in kPalettes) {
    if (p.id == id) return p;
  }
  return kLavenderPalette;
}

AppThemeId themeIdFromName(String? name) {
  switch (name) {
    case 'lavender':
      return AppThemeId.lavender;
    case 'violet':
      return AppThemeId.violet;
    case 'neon':
      return AppThemeId.neon;
    case 'classic':
      return AppThemeId.classic;
    case 'light':
      return AppThemeId.light;
    default:
      return AppThemeId.lavender;
  }
}

ThemeData buildAppTheme(AppPalette palette) {
  final brightness = palette.dark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: palette.id == AppThemeId.lavender ? AppColors.violet : palette.gradientBottom,
    brightness: brightness,
  ).copyWith(
    primary: palette.accent,
    onPrimary: palette.accentText,
    secondary: palette.present,
    surface: palette.sheetBg,
    onSurface: palette.tileText,
  );
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Tajawal',
  );
  final text = base.textTheme.apply(
    fontFamily: 'Tajawal',
    bodyColor: palette.title,
    displayColor: palette.title,
  );
  final styledText = text.copyWith(
    displayLarge: text.displayLarge?.copyWith(fontFamily: 'Cairo', fontWeight: FontWeight.w900),
    displayMedium: text.displayMedium?.copyWith(fontFamily: 'Cairo', fontWeight: FontWeight.w900),
    displaySmall: text.displaySmall?.copyWith(fontFamily: 'Cairo', fontWeight: FontWeight.w900),
    headlineLarge: text.headlineLarge?.copyWith(fontFamily: 'Cairo', fontWeight: FontWeight.w900),
    headlineMedium: text.headlineMedium?.copyWith(fontFamily: 'Cairo', fontWeight: FontWeight.w900),
    headlineSmall: text.headlineSmall?.copyWith(fontFamily: 'Cairo', fontWeight: FontWeight.w900),
    titleLarge: text.titleLarge?.copyWith(fontFamily: 'Cairo', fontWeight: FontWeight.w900),
  );
  return base.copyWith(
    textTheme: styledText,
    scaffoldBackgroundColor: palette.gradientTop,
    canvasColor: palette.sheetBg,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: palette.icon),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: palette.dark ? const Color(0xFF160E33) : AppColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: palette.sheetBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: TextStyle(
        color: palette.dark ? Colors.white : palette.title,
        fontSize: 22,
        fontWeight: FontWeight.w900,
        fontFamily: 'Cairo',
      ),
      contentTextStyle: TextStyle(
        color: palette.dark ? const Color(0xFFE4DDFB) : const Color(0xFF45376F),
        fontSize: 15,
        height: 1.5,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}
