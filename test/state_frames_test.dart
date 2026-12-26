@Tags(['shots'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/features/team/player_screen.dart';

/// Frames for the states a manager lands in on the market and the transfer
/// card: a filter that matches nobody, and an offer box in its three states
/// (ready, held down, and the quiet state that cannot send).
Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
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
              ..addFont(
                  Future.value(ByteData.sublistView(f.readAsBytesSync()))))
            .load();
        break;
      }
    }
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
  });

  Future<void> shot(WidgetTester t, String name, Size size) async {
    for (var pass = 0; pass < 2; pass++) {
      await t.pump(const Duration(milliseconds: 120));
      await _decodeImages(t);
    }
    await t.pump(const Duration(milliseconds: 50));
    await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
            'goldens/states/${name}_${size.width.toInt()}x${size.height.toInt()}.png'));
  }

  testWidgets('market empty and the three offer-box states', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    await t.pumpWidget(_wrap(const MarketScreen()));
    await t.pump(const Duration(milliseconds: 300));
    await t.enterText(find.byType(TextField).first, 'zzzzzz');
    await t.pump(const Duration(milliseconds: 300));
    await shot(t, 'market_empty', const Size(844, 390));

    final s = AppState.I;
    final mine = s.club!.id;
    final player = s.clubs.firstWhere((c) => c.id != mine).players.first;
    await t.pumpWidget(_wrap(PlayerScreen(player: player)));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('عرض').first);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await shot(t, 'offer_box', const Size(844, 390));

    await t.enterText(find.byType(TextField).first, '');
    await t.pump(const Duration(milliseconds: 200));
    await shot(t, 'offer_box_off', const Size(844, 390));

    await t.enterText(find.byType(TextField).first, '5000000');
    await t.pump(const Duration(milliseconds: 200));
    final press = await t.startGesture(t.getCenter(find.text('ابعت')));
    await t.pump(const Duration(milliseconds: 150));
    await shot(t, 'offer_box_pressed', const Size(844, 390));
    await press.cancel();
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
  });
}
