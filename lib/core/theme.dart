import 'package:flutter/material.dart';

/// Palette and type scale taken from the approved design tokens
/// (design-tokens-ar.md). Mock-up pixels are divided by ~2.75 for logical
/// layout, and no text drops below 15 logical px.
class C {
  // Palette measured off the approved reference screens: a bright blue page,
  // white lists, one dark navy bar on top, gold only for medals and stars.
  static const bg = Color(0xFF005BB4);        // page blue
  static const bgTop = Color(0xFF006DCF);     // page blue, lighter
  static const surface = Color(0xFFFFFFFF);   // white card
  static const surface2 = Color(0xFFE9F2FB);  // light blue block
  static const statusCard = Color(0xFF1396E6); // featured card
  static const cardBorder = Color(0xFFCFE0F0);
  static const rowDivider = Color(0xFFDCE8F4);
  static const barBorder = Color(0xFF0A3A5C);
  static const inputBorder = Color(0xFFB9CFE4);

  static const topBar = Color(0xFF052239);    // the only dark bar

  static const accent = Color(0xFFC9A227);     // gold, medals and stars
  static const accentSoft = Color(0xFFFFDA32); // yellow icons
  static const accentDeep = Color(0xFF1396E6); // featured blue

  static const cream = Color(0xFF043B6E);      // body text on white
  static const muted = Color(0xFF4A6B8A);
  static const faint = Color(0xFF7A93AC);
  static const faintest = Color(0xFF9DB0C4);

  static const badgeBg = Color(0xFFFFF6D6);
  static const badgeBorder = Color(0xFFE8C86A);
  static const badgeText = Color(0xFF8A6A00);

  static const selected = Color(0xFFDCEEFF);
  static const green = Color(0xFF2FBF4F);      // primary button
  static const red = Color(0xFFE5484D);
  static const warning = Color(0xFFFFDA32);    // yellow

  static const tabActive = Color(0xFF005BB4);
  static const tabIdle = Color(0xFF4A6B8A);

  // kept for call sites that still reference the old names
  static const gold = accent;
  static const goldSoft = accentSoft;
  static const goldDeep = accentDeep;
  static const line = cardBorder;
  static const amber = warning;
}

Color ratingColor(int? r) {
  if (r == null) return C.muted;
  if (r >= 80) return C.green;
  if (r >= 65) return C.badgeText;
  return C.red;
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Almarai',
    scaffoldBackgroundColor: C.bg,
  );
  return base.copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.accent,
      brightness: Brightness.dark,
    ).copyWith(primary: C.accent, surface: C.surface),
    textTheme: base.textTheme.apply(
      fontFamily: 'Almarai',
      bodyColor: C.cream,
      displayColor: C.cream,
    ),
    splashFactory: InkSparkle.splashFactory,
  );
}

/// Body text. Almarai, never below 15.
TextStyle ts({
  double size = 15,
  FontWeight weight = FontWeight.w400,
  Color color = C.cream,
  double height = 1.5,
  double? letterSpacing,
  String family = 'Almarai',
}) => TextStyle(
  fontFamily: family,
  fontSize: size < 15 ? 15 : size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: letterSpacing,
  decoration: TextDecoration.none,
);

/// Screen title: Amiri 700.
TextStyle titleStyle({double size = 28, Color color = C.cream}) => TextStyle(
  fontFamily: 'Almarai',
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: color,
  height: 1.3,
);

/// Section heading: Amiri 700.
TextStyle sectionStyle({double size = 18, Color color = C.cream}) => TextStyle(
  fontFamily: 'Almarai',
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: color,
  height: 1.3,
);

/// Numbers and values: IBM Plex Sans Arabic 700.
TextStyle numStyle({
  double size = 15,
  Color color = C.cream,
  FontWeight weight = FontWeight.w700,
}) => TextStyle(
  fontFamily: 'Almarai',
  fontSize: size < 15 ? 15 : size,
  fontWeight: weight,
  color: color,
  height: 1.3,
  decoration: TextDecoration.none,
);

/// Kicker / small label: Almarai 700 with tracking.
TextStyle kickerStyle({double size = 15, Color color = C.badgeText}) =>
    TextStyle(
      fontFamily: 'Almarai',
      fontSize: size < 15 ? 15 : size,
      fontWeight: FontWeight.w700,
      color: color,
      letterSpacing: 2,
    );
