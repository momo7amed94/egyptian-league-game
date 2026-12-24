@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/home/home_screen.dart';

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
    AppState.I.fillLineupByPosition();
    AppState.I.seasonStart = DateTime.now().subtract(const Duration(days: 3));
    AppState.I.currentRound = 2;
  });

  testWidgets('shot: club pick 844x390', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump();
    // The crests are bundled assets: they decode off the frame clock, so the
    // shot has to wait for them instead of catching empty cards.
    final ctx = t.element(find.byType(ClubPickScreen));
    await t.runAsync(() async {
      for (final c in AppState.I.clubs) {
        await precacheImage(AssetImage('assets/logos_big/logo_${c.id}.png'), ctx);
      }
    });
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(ClubPickScreen),
        matchesGoldenFile('goldens/build_club_pick_844x390.png'));
  });

  testWidgets('shot: home 844x390', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const HomeScreen()));
    await t.pump();
    final ctx = t.element(find.byType(HomeScreen));
    await t.runAsync(() async {
      for (final c in AppState.I.clubs) {
        await precacheImage(AssetImage('assets/logos_big/logo_${c.id}.png'), ctx);
      }
    });
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(HomeScreen),
        matchesGoldenFile('goldens/build_home_844x390.png'));
  });
}
