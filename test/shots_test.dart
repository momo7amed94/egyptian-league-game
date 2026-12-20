@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/extra/scouting_screen.dart';
import 'package:egyptleague/features/market/scout_screen.dart';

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
    await AppState.I.loadDemo();
    AppState.I.fillLineupByPosition();
    // A season already under way, so the next opponent and his report exist.
    AppState.I.seasonStart = DateTime.now().subtract(const Duration(days: 3));
    AppState.I.currentRound = 2;
  });

  testWidgets('shot: analyst screen', (t) async {
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ScoutingScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(ScoutingScreen),
      matchesGoldenFile('goldens/analyst_screen.png'),
    );
  });

  testWidgets('shot: scout screen', (t) async {
    final s = AppState.I;
    s.budget = 90000000;
    s.scoutEndsAt = null;
    s.scoutIds.clear();
    s.currentRound = 3;
    s.scoutRound = 0;
    s.sendScout(group: 'MID', minRating: 65);
    s.scoutEndsAt = DateTime.now().subtract(const Duration(minutes: 1));
    t.view.physicalSize = const Size(420, 1500);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ScoutScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(ScoutScreen),
      matchesGoldenFile('goldens/scout_screen.png'),
    );
  });
}
