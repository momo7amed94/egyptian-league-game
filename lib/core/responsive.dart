import 'package:flutter/material.dart';

/// The three device families the app is laid out for.
///
/// The breakpoints live here and nowhere else: a screen asks for its class
/// instead of testing widths itself, so a phone, a tablet and a browser window
/// never disagree about which layout they are.
enum ScreenClass { phone, tablet, web }

class R {
  /// Width breakpoints, in logical pixels.
  static const double tabletFrom = 1000;
  static const double webFrom = 1500;

  static ScreenClass klassOf(Size size) {
    if (size.width >= webFrom) return ScreenClass.web;
    if (size.width >= tabletFrom) return ScreenClass.tablet;
    return ScreenClass.phone;
  }

  static ScreenClass of(BuildContext c) => klassOf(MediaQuery.sizeOf(c));

  static bool isPhone(BuildContext c) => of(c) == ScreenClass.phone;
  static bool isTablet(BuildContext c) => of(c) == ScreenClass.tablet;
  static bool isWeb(BuildContext c) => of(c) == ScreenClass.web;

  /// How tall a sheet or dialog may get. A phone in landscape has very little
  /// height, so it is allowed to use almost all of it; a wide screen keeps a
  /// margin instead of running into the edges.
  static double sheetMaxHeight(BuildContext c) =>
      MediaQuery.sizeOf(c).height * (isPhone(c) ? 0.94 : 0.86);

  /// Sheets stop widening past a readable column on bigger screens.
  static double sheetMaxWidth(BuildContext c) => switch (of(c)) {
        ScreenClass.phone => double.infinity,
        ScreenClass.tablet => 640,
        ScreenClass.web => 720,
      };

  /// Decorative art (club badges, avatars) scales with the shortest side, so a
  /// 390-pixel-tall phone does not spend its height on a 72-pixel crest.
  static double artScale(BuildContext c) {
    final h = MediaQuery.sizeOf(c).height;
    if (h >= 700) return 1.0;
    if (h >= 520) return 0.85;
    if (h >= 430) return 0.72;
    return 0.6;
  }

  /// Vertical rhythm for sheets and dialogs.
  static double gap(BuildContext c, double base) => base * artScale(c);
}
