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

Widget _wrap(Widget child) => MaterialApp(
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

Future<void> _decodeImages(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      final w = e.widget as Image;
      try {
        await precacheImage(w.image, e);
      } catch (_) {}
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final f in ['Almarai-400.ttf', 'Almarai-700.ttf']) {
      final loader = FontLoader(f.contains('700') ? 'Almarai-Bold' : 'Almarai')
        ..addFont(
            Future.value(ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync())));
      await loader.load();
    }
    final sdk = Platform.environment['FLUTTER_ROOT'];
    for (final path in [
      if (sdk != null) '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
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
    freezeClock(DateTime(2026, 12, 24, 18, 30));
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    s.seasonStart = DateTime.now().subtract(const Duration(days: 5));
    s.currentRound = 2;
    s.syncToNow();
  });

  testWidgets('home preview 844x390', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(KeyedSubtree(
        key: const ValueKey('home-preview'), child: const HomeScreen())));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    final err = t.takeException();
    if (err != null) fail('home threw: $err');
    for (var pass = 0; pass < 2; pass++) {
      await t.pump(const Duration(milliseconds: 120));
      await _decodeImages(t);
    }
    await t.pump(const Duration(milliseconds: 50));
    await expectLater(find.byType(HomeScreen),
        matchesGoldenFile('goldens/home_preview/home_844x390.png'));
  });
}
