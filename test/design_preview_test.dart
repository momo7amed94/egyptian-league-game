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
