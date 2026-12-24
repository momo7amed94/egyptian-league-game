@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/team/formation_screen.dart';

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
    await AppState.I.loadDemo();
    AppState.I.fillLineupByPosition();
    // The sheet is opened the way a manager opens it: the lineup is not locked.
    AppState.I.markMatchWatched();
  });

  /// The page is long on a landscape phone: walk down until the box is on
  /// screen, the same way a thumb would.
  Future<void> reveal(WidgetTester t, String label) async {
    for (var i = 0; i < 14; i++) {
      final f = find.text(label);
      if (f.evaluate().isNotEmpty && f.hitTestable().evaluate().isNotEmpty) {
        return;
      }
      await t.drag(find.byType(ListView).first, const Offset(0, -260));
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(844, 1400);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const Directionality(
          textDirection: TextDirection.rtl, child: FormationScreen()),
    ));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('shot: formation with the two boxes', (t) async {
    await open(t);

    await expectLater(find.byType(FormationScreen),
        matchesGoldenFile('goldens/tactics_formation_844x390.png'));
  });

  testWidgets('shot: shape sheet', (t) async {
    await open(t);

    await t.tap(find.ancestor(
        of: find.text('التشكيل'), matching: find.byType(InkWell)).first);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    // The sheet is its own route: capture the whole app, not the screen.
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/tactics_shape_sheet_844x390.png'));
  });

  testWidgets('shot: style sheet', (t) async {
    await open(t);

    await t.tap(find.ancestor(
        of: find.text('الأسلوب'), matching: find.byType(InkWell)).first);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/tactics_style_sheet_844x390.png'));
  });
}
