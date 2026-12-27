@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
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
    freezeClock(DateTime(2026, 12, 28, 20, 30));
    final s = AppState.I;
    await s.loadDemo();
    s.club = s.clubs.first;
    s.fillLineupByPosition();
  });

  testWidgets('the tactics screen says it is locked', (t) async {
    final s = AppState.I;
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    s.matchWatched = false;
    s.lastPlayedDay = s.todayKey;
    await t.pumpWidget(_wrap(KeyedSubtree(
        key: const ValueKey('locked'), child: const GamePlanScreen())));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await expectLater(find.byType(GamePlanScreen),
        matchesGoldenFile('goldens/locked/game_plan_locked_844x390.png'));

    s.markMatchWatched();
    await t.pumpWidget(_wrap(KeyedSubtree(
        key: const ValueKey('open'), child: const GamePlanScreen())));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await expectLater(find.byType(GamePlanScreen),
        matchesGoldenFile('goldens/locked/game_plan_open_844x390.png'));
  });
}
