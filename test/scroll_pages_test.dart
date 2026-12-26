@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/extra/cup_screen.dart';
import 'package:egyptleague/features/league/league_screen.dart';
import 'package:egyptleague/features/matches/matches_screen.dart';
import 'package:egyptleague/features/team/team_screen.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/market/offers_screen.dart';
import 'package:egyptleague/features/extra/my_transfers_screen.dart';
import 'package:egyptleague/features/extra/sponsors_screen.dart';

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
    final s = AppState.I;
    freezeClock(DateTime(2026, 12, 18, 18, 30));
    await s.loadDemo();
    s.fillLineupByPosition();
    s.seasonStart = DateTime(2026, 12, 18, 18, 30);
    // Six real rounds through the app's own engine, one per day, so the table
    // on the frame carries the numbers a player actually sees, not a row of
    // zeros from a season that never kicked off.
    for (var d = 1; d <= 6; d++) {
      freezeClock(DateTime(2026, 12, 18 + d, 18, 30));
      s.syncToNow();
    }
    freezeClock(DateTime(2026, 12, 24, 18, 30));
  });

  Future<void> shot(WidgetTester t, String name, Widget screen, Size size,
      {double scroll = 0}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(KeyedSubtree(
        key: ValueKey('scroll-$name-${size.width}-$scroll'), child: screen)));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    if (scroll > 0) {
      await t.drag(find.byType(ListView).first, Offset(0, -scroll));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
    }
    final err = t.takeException();
    if (err != null) fail('$name threw: $err');
    for (var pass = 0; pass < 2; pass++) {
      await t.pump(const Duration(milliseconds: 120));
      await _decodeImages(t);
    }
    await t.pump(const Duration(milliseconds: 50));
    await expectLater(
        find.byWidgetPredicate((w) => w.runtimeType == screen.runtimeType),
        matchesGoldenFile('goldens/scroll/${name}_${size.width.toInt()}x${size.height.toInt()}.png'));
  }

  const sizes = [
    Size(844, 390),
    Size(1280, 800),
    Size(1600, 900),
  ];

  testWidgets('core pages at the three sizes, header scrolls away', (t) async {
    for (final size in sizes) {
      await shot(t, 'matches', const MatchesScreen(), size);
      await shot(t, 'matches_scrolled', const MatchesScreen(), size, scroll: 320);
      await shot(t, 'league', const LeagueScreen(), size);
      await shot(t, 'cup', const CupScreen(), size);
      await shot(t, 'team', const TeamScreen(), size);
      await shot(t, 'team_scrolled', const TeamScreen(), size, scroll: 300);
      await shot(t, 'market', const MarketScreen(), size);
      await shot(t, 'formation', const FormationScreen(), size);
      await shot(t, 'offers', const OffersScreen(), size);
      await shot(t, 'my_transfers', const MyTransfersScreen(), size);
      await shot(t, 'my_transfers_scrolled', const MyTransfersScreen(), size,
          scroll: 120);
      await shot(t, 'sponsors', const SponsorsScreen(), size);
      await shot(t, 'sponsors_scrolled', const SponsorsScreen(), size,
          scroll: 200);
    }
  });
}
