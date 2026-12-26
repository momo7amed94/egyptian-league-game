import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/extra/cup_screen.dart';
import 'package:egyptleague/features/league/league_screen.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/features/market/offers_screen.dart';
import 'package:egyptleague/features/matches/matches_screen.dart';
import 'package:egyptleague/features/extra/my_transfers_screen.dart';
import 'package:egyptleague/features/extra/sponsors_screen.dart';
import 'package:egyptleague/features/home/home_screen.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/team/team_screen.dart';

/// Two rules the manager set, checked on the screens built so far:
///   1. no text under 15 logical pixels, anywhere on the page;
///   2. nothing stays fixed at the top — the header rides with the scroll.
/// A screen added to this list keeps both rules for good.
Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

/// Every size the screen actually paints as words, smallest first. An icon is
/// a glyph in a font of its own, so it is not counted as text.
List<double> _fontSizes(WidgetTester t) {
  final out = <double>[];
  for (final e in find.byType(RichText).evaluate()) {
    final style = (e.widget as RichText).text.style;
    final size = style?.fontSize;
    if (size == null) continue;
    if (style?.fontFamily == 'MaterialIcons') continue;
    out.add(size);
  }
  out.sort();
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
  });

  final screens = <String, (Widget, String)>{
    'matches': (const MatchesScreen(), 'الماتشات'),
    'cup': (const CupScreen(), 'كأس مصر'),
    'offers': (const OffersScreen(), 'العروض'),
    'league': (const LeagueScreen(), 'جدول الدوري'),
    'market': (const MarketScreen(), 'السوق'),
    'team': (const TeamScreen(), 'لياقة'),
    'formation': (const FormationScreen(), 'التشكيل والتكتيك'),
    'home': (const HomeScreen(), 'الدوري المصري · الجولة'),
    'my_transfers': (const MyTransfersScreen(), 'انتقالاتي'),
    'sponsors': (const SponsorsScreen(), 'الرعاة'),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key}: text is at least 15px and the header scrolls',
        (t) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);

      await t.pumpWidget(_wrap(entry.value.$1));
      await t.pump(const Duration(milliseconds: 300));

      final sizes = _fontSizes(t);
      expect(sizes, isNotEmpty, reason: '${entry.key} painted no text');
      expect(sizes.first, greaterThanOrEqualTo(15.0),
          reason:
              '${entry.key} paints text at ${sizes.first}px, below the 15px rule');

      final header = find.textContaining(entry.value.$2);
      expect(header, findsWidgets, reason: '${entry.key} lost its title');
      final before = t.getTopLeft(header.first).dy;
      await t.drag(header.first, const Offset(0, -160));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 120));
      }
      // A header that scrolled out of the tree has scrolled away; one that is
      // still painted has to have moved up.
      final still = find.textContaining(entry.value.$2);
      if (still.evaluate().isNotEmpty) {
        expect(t.getTopLeft(still.first).dy, lessThan(before),
            reason:
                '${entry.key} keeps its header fixed instead of scrolling');
      }
      expect(t.takeException(), isNull);
    });
  }
}
