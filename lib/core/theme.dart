import 'package:flutter/material.dart';

/// Palette and type scale taken from the approved design tokens
/// (design-tokens-ar.md). Mock-up pixels are divided by ~2.75 for logical
/// layout, and no text drops below 15 logical px.
class C {
  static const bg = Color(0xFF12101A);
  static const bgTop = Color(0xFF241338);
  static const surface = Color(0xFF1A1821);
  static const surface2 = Color(0xFF281E37);
  static const cardBorder = Color(0xFF433F44);
  static const rowDivider = Color(0xFF333037);
  static const barBorder = Color(0xFF504C50);
  static const inputBorder = Color(0xFF4B484C);

  static const accent = Color(0xFF68299E);
  static const accentSoft = Color(0xFFB071E8);
  static const accentDeep = Color(0xFF2A0F3E);

  static const cream = Color(0xFFEFE7DA);
  static const muted = Color(0xFFB1ABA4);
  static const faint = Color(0xFF807C7A);
  static const faintest = Color(0xFF6A6667);

  static const badgeBg = Color(0xFF2B203B);
  static const badgeBorder = Color(0xFF543971);
  static const badgeText = Color(0xFFD9B8FA);

  static const selected = Color(0xFF281E37);
  static const green = Color(0xFF9BE7C4);
  static const red = Color(0xFFF0A6A6);
  static const warning = Color(0xFFF2C230);

  static const tabActive = Color(0xFFB071E8);
  static const tabIdle = Color(0xFF757170);

  // kept for call sites that still reference the old names
  static const gold = accent;
  static const goldSoft = accentSoft;
  static const goldDeep = accentDeep;
  static const line = cardBorder;
  static const amber = warning;

  // aliases the current screens use (mapped onto the original tokens)
  static const topBar = accentDeep;
  static const danger = red;
  static const bgDeep = bgTop;
  static const surface3 = surface2;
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
