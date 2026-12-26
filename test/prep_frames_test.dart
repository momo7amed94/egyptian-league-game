@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/home/home_screen.dart';
import 'package:egyptleague/features/matches/matches_screen.dart';

/// شاشة الإعداد والعداد: من أول يوم لحد ما الجولة ١ تبدأ.
Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

/// Decodes every image on screen before the frame is taken, so a crest shows
/// instead of the circle that is still waiting for it.
Future<void> settleImages(WidgetTester t) async {
  for (var pass = 0; pass < 2; pass++) {
    await t.pump(const Duration(milliseconds: 120));
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        final w = e.widget as Image;
        try {
          await precacheImage(w.image, e);
        } catch (_) {
          // A missing file falls back to the widget's own placeholder.
        }
      }
    });
  }
  await t.pump(const Duration(milliseconds: 50));
}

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
    freezeClock(DateTime(2026, 12, 26, 12, 0));
    final s = AppState.I;
    await s.loadDemo();
    s.club = null;
    await s.pickClub(s.clubs.first);
    s.seasonStart = appNow();
    s.currentRound = 1;
    s.results.clear();
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
  });

  testWidgets('prep countdown frames', (t) async {
    final s = AppState.I;
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    for (final day in [0, 1, 2]) {
      s.seasonStart = appNow().subtract(Duration(days: day));
      for (final screen in <String, Widget>{
        'home': const HomeScreen(),
        'matches': const MatchesScreen(),
      }.entries) {
        await t.pumpWidget(_wrap(KeyedSubtree(
            key: ValueKey('${screen.key}-$day'), child: screen.value)));
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 120));
        }
        await settleImages(t);
        await expectLater(
            find.byWidgetPredicate(
                (w) => w.runtimeType == screen.value.runtimeType),
            matchesGoldenFile(
                'goldens/prep/${screen.key}_day${day + 1}_844x390.png'));
      }
    }
  });
}
