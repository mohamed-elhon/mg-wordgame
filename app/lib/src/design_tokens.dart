import 'package:flutter/material.dart';

/// ألوان الهوية البصرية الجديدة للعبة Kalimat | كلمات.
class AppColors {
  AppColors._();

  /// أخضر نعناعي — اللون الأساسي للأزرار الصحيحة والتقدم.
  static const Color mint = Color(0xFF22C593);

  /// كهرماني — التلميح، البطاقات الذهبية والتمييز.
  static const Color amber = Color(0xFFF59E0B);

  /// بنفسجي — اللون الرئيسي للهوية وبطاقة التحدي.
  static const Color violet = Color(0xFF7C3AED);

  /// سماوي — نمط هادئ وعناصر مساعدة.
  static const Color sky = Color(0xFF38BDF8);

  /// وردي — نمط خبير ولمسات مميزة.
  static const Color pink = Color(0xFFEC4899);

  /// خلفية الثيم الفاتح الجديد.
  static const Color lavenderBg = Color(0xFFF5F3FF);

  /// لون النصوص الأساسي في الثيم الفاتح.
  static const Color ink = Color(0xFF312E81);

  /// لون النصوص الثانوية.
  static const Color muted = Color(0xFF6D6A85);

  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceBorder = Color(0xFFE7E1F8);
  static const Color tileGrey = Color(0xFFD8D2E8);
}

/// مسافات موحدة للواجهة.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

/// أنصاف أقطار الزوايا (بطاقات كبيرة دائرية).
class AppRadii {
  AppRadii._();

  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}

/// الظلال الناعمة المستخدمة في البطاقات والخانات.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x140F172A),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> tile = [
    BoxShadow(
      color: Color(0x0D0F172A),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> key = [
    BoxShadow(
      color: Color(0x120F172A),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];
}

/// رموز التصميم المجمعة (تُستخدم في الاختبارات وفي الواجهات).
class AppDesignTokens {
  AppDesignTokens._();

  static const Color primary = AppColors.mint;
  static const Color primaryDark = AppColors.violet;
  static const Color secondary = AppColors.amber;
  static const Color accentSky = AppColors.sky;
  static const Color accentPink = AppColors.pink;
  static const Color backgroundLight = AppColors.lavenderBg;

  static const double cardRadius = AppRadii.lg;
  static const double buttonRadius = AppRadii.md;
  static const double tileRadius = AppRadii.md;

  static const LinearGradient dailyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
  );
}
