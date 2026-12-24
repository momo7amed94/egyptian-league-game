@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/auth/login_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final f in ['Almarai-400.ttf', 'Almarai-700.ttf']) {
      final loader = FontLoader(f.contains('700') ? 'Almarai-Bold' : 'Almarai')
        ..addFont(
          Future.value(
            ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync()),
          ),
        );
      await loader.load();
    }
    final sdk = Platform.environment['FLUTTER_ROOT'];
    for (final path in [
      if (sdk != null)
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      'build/flutter_assets/fonts/MaterialIcons-Regular.otf',
    ]) {
      final f = File(path);
      if (f.existsSync()) {
        await (FontLoader('MaterialIcons')
              ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
            .load();
        break;
      }
    }
    await AppState.I.loadDemo();
    AppState.I.club = null;
  });

  Future<void> warmCrests(WidgetTester t, Finder screen) async {
    final ctx = t.element(screen);
    await t.runAsync(() async {
      for (final c in AppState.I.clubs) {
        await precacheImage(AssetImage('assets/logos_big/logo_${c.id}.png'), ctx);
      }
    });
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('shot: club pick portrait 390x844', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump();
    await warmCrests(t, find.byType(ClubPickScreen));
    await expectLater(find.byType(ClubPickScreen),
        matchesGoldenFile('goldens/prelogin_club_pick_390x844.png'));
  });

  testWidgets('shot: club pick scrolled 390x844', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump();
    await warmCrests(t, find.byType(ClubPickScreen));
    await t.drag(find.byType(CustomScrollView), const Offset(0, -260));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(ClubPickScreen),
        matchesGoldenFile('goldens/prelogin_club_pick_scrolled_390x844.png'));
  });

  testWidgets('shot: login 844x390', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const LoginScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    // The page scrolls; the shot shows the sign-in form itself.
    await t.drag(find.byType(ListView).first, const Offset(0, -300));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(LoginScreen),
        matchesGoldenFile('goldens/prelogin_login_844x390.png'));
  });

  testWidgets('shot: club pick landscape 844x390', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump();
    await warmCrests(t, find.byType(ClubPickScreen));
    await expectLater(find.byType(ClubPickScreen),
        matchesGoldenFile('goldens/prelogin_club_pick_844x390.png'));
  });

  testWidgets('shot: club pick landscape scrolled 844x390', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump();
    await warmCrests(t, find.byType(ClubPickScreen));
    await t.drag(find.byType(CustomScrollView), const Offset(0, -260));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(ClubPickScreen),
        matchesGoldenFile('goldens/prelogin_club_pick_scrolled_844x390.png'));
  });
}
