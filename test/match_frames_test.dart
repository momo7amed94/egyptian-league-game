@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/matches/live_match_screen.dart';
import 'package:egyptleague/features/matches/match_result_screen.dart';
import 'package:egyptleague/features/matches/match_stats_screen.dart';
import 'package:egyptleague/features/matches/match_studio_screen.dart';
import 'package:egyptleague/features/matches/match_view_screen.dart';

/// The five match screens at the three sizes the app is built for. A frame is
/// taken from the real season, so what is reviewed is what the phone draws.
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
    freezeClock(DateTime(2026, 12, 26, 11, 0));
    final s = AppState.I;
    await s.loadDemo();
    s.seasonStart =
        DateTime.now().subtract(const Duration(days: AppState.prepDays + 1));
    s.currentRound = 1;
    s.results.clear();
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
    s.syncToNow();
    s.markMatchWatched();
    s.fillLineupByPosition();
  });

  testWidgets('match screens at the three sizes', (t) async {
    final s = AppState.I;
    final f = s.schedule.firstWhere((x) => s.results.containsKey(x.id));
    final r = s.results[f.id]!;
    final screens = <String, Widget>{
      'match_studio': MatchStudioScreen(fixture: f),
      'match_view': MatchViewScreen(fixture: f, result: r),
      'match_result': MatchResultScreen(fixture: f),
      'match_stats': MatchStatsScreen(fixture: f),
      'live_match': LiveMatchScreen(fixture: f),
    };
    const sizes = <(String, Size)>[
      ('844x390', Size(844, 390)),
      ('1280x800', Size(1280, 800)),
      ('1600x900', Size(1600, 900)),
    ];
    for (final size in sizes) {
      for (final e in screens.entries) {
        t.view.physicalSize = size.$2;
        t.view.devicePixelRatio = 1.0;
        await t.pumpWidget(_wrap(KeyedSubtree(
            key: ValueKey('${e.key}-${size.$1}'), child: e.value)));
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 120));
        }
        await expectLater(
            find.byWidgetPredicate((w) => w.runtimeType == e.value.runtimeType),
            matchesGoldenFile('goldens/matches/${e.key}_${size.$1}.png'));
      }
    }
    addTearDown(t.view.reset);
  });
}
