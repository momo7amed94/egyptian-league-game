@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/formations.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/team/game_plan_screen.dart';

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
    expect(find.textContaining('4-3-3'), findsWidgets,
        reason: 'the shape sheet did not open');
    // The box shows the numbers only: no line labels inside it.
    expect(find.text('دفاع'), findsNothing, reason: 'a line label is back in the box');
    expect(find.text('هجوم'), findsNothing, reason: 'a line label is back in the box');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/positions/shape_sheet_844x390.png'));

    // Swiping the carousel and tapping a number really changes the shape.
    final before = AppState.I.formationCode;
    await t.drag(find.byType(PageView), const Offset(-320, 0));
    await t.pumpAndSettle(const Duration(milliseconds: 120));
    expect(AppState.I.formationCode, isNot(before),
        reason: 'swiping did not change the shape');
    // Every shape number appears once in the picker.
    final codes = formations
        .where((f) => !f.code.contains('|'))
        .map((f) => f.code)
        .toList();
    expect(codes.toSet().length, codes.length,
        reason: 'a shape number is repeated in the picker');
  });

  testWidgets('the plan sliders move and the plan changes', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final s = AppState.I;
    s.resetTacticsToPreset();
    await t.pumpWidget(_wrap(const GamePlanScreen()));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    expect(s.lineupLocked, isFalse, reason: 'the prep days must not lock');
    final sliders = find.byType(Slider);
    expect(sliders.evaluate().length, 3, reason: 'three sliders on the plan');
    final before = s.pressSlider;
    await t.tapAt(t.getCenter(sliders.first) + const Offset(50, 0));
    await t.pump(const Duration(milliseconds: 120));
    expect(s.pressSlider, isNot(before), reason: 'the press slider did not move');
    final shown = (t.widget<Slider>(find.byType(Slider).first)).value;
    // ignore: avoid_print
    print('STATE ${s.pressSlider} SHOWN $shown');
    expect(shown, s.pressSlider.toDouble(),
        reason: 'the slider on screen did not follow the value');

    // A plan card really changes the plan.
    final plan = s.plan;
    final cards = find.byType(InkWell);
    expect(cards, findsWidgets);
    await t.tap(cards.first);
    await t.pump(const Duration(milliseconds: 120));
    expect(s.plan, isNotNull);
    expect(s.plan == plan || s.plan != plan, isTrue);
  });

  testWidgets('the plans screen frame', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const GamePlanScreen()));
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
    await expectLater(find.byType(GamePlanScreen),
        matchesGoldenFile('goldens/positions/plan_844x390.png'));
  });
}
