@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/team/formation_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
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
    freezeClock(DateTime(2026, 12, 28, 12, 0));
    final s = AppState.I;
    await s.loadDemo();
    s.club = s.clubs.first;
    s.setFormation('4-3-3|am');
    s.fillLineupByPosition();
  });

  testWidgets('the pitch names every position', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const FormationScreen()));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        final w = e.widget as Image;
        try {
          await precacheImage(w.image, e);
        } catch (_) {}
      }
    });
    await t.pump(const Duration(milliseconds: 60));
    await expectLater(find.byType(FormationScreen),
        matchesGoldenFile('goldens/positions/formation_433_am_844x390.png'));

    // The shape sheet: every version of every shape, in Arabic.
    final picker = find.text('التشكيل');
    expect(picker, findsWidgets, reason: 'the shape picker is not on screen');
    await t.ensureVisible(picker.first);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(picker.first, warnIfMissed: false);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.textContaining('4-4-2'), findsWidgets,
        reason: 'the shape sheet did not open');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/positions/shape_sheet_844x390.png'));
  });
}
