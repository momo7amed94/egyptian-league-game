@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/extra/design_preview_screen.dart';
import 'package:egyptleague/widgets/design.dart';

final List<String> problems = [];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final f in ['Almarai-400.ttf', 'Almarai-700.ttf']) {
      final loader = FontLoader(f.contains('700') ? 'Almarai-Bold' : 'Almarai')
        ..addFont(Future.value(
            ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync())));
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
    freezeClock(DateTime(2026, 12, 24, 18, 30));
    final s = AppState.I;
    await s.loadDemo();
    s.club = s.clubs.firstWhere((c) => c.id == 7);
  });

  for (final entry in const [
    ('844x390', Size(844, 390)),
    ('1280x800', Size(1280, 800)),
    ('1600x900', Size(1600, 900)),
  ]) {
    testWidgets('design system at ${entry.$1}', (t) async {
      t.view.physicalSize = entry.$2;
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        home: const Directionality(
            textDirection: TextDirection.rtl, child: DesignPreviewScreen()),
      ));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 120));
      }
      final err = t.takeException();
      if (err != null) {
        problems.add('${entry.$1}: ${err.toString().split('\n').first}');
      }
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/design/design_${entry.$1}.png'));
    });
  }

  testWidgets('motion: idle, pressed, released', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: C.bg,
          body: Center(
            child: SizedBox(
              width: 320,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: 'ابدأ المباراة',
                    icon: Icons.play_arrow_rounded,
                    onTap: () {},
                  ),
                  const SizedBox(height: 14),
                  AppButton.secondary(
                    label: 'التشكيلة',
                    icon: Icons.groups_outlined,
                    onTap: () {},
                  ),
                  const SizedBox(height: 14),
                  AppButton.ghost(
                    label: 'رجوع',
                    trailingIcon: Icons.arrow_forward,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/design/motion_1_idle.png'));

    // Finger down: the button compresses and its shadow settles.
    final centre = t.getCenter(find.text('ابدأ المباراة'));
    final g = await t.startGesture(centre);
    await t.pump(const Duration(milliseconds: 120));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/design/motion_2_pressed.png'));

    // Finger up: it springs back.
    await g.up();
    await t.pump(const Duration(milliseconds: 160));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/design/motion_3_released.png'));
  });

  testWidgets('no overflow on the design page', (t) async {
    // ignore: avoid_print
    print('DESIGN_PROBLEMS: ${problems.length}');
    for (final p in problems) {
      // ignore: avoid_print
      print('DESIGN_PROBLEM $p');
    }
    expect(problems, isEmpty);
  });
}
