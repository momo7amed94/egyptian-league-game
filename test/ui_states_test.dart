import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/features/team/player_screen.dart';

/// The states a manager can land in on the market and transfer screens: a
/// filter that matches nobody, and an offer box that cannot send a number the
/// club could not answer. Both have to say so on screen, not leave the page
/// blank and not send a zero.
Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
  });

  testWidgets('the market names the filters that left nothing', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const MarketScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('مفيش لاعب مطابق'), findsNothing);

    await t.enterText(find.byType(TextField).first, 'zzzzzz');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('مفيش لاعب مطابق'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the offer box will not send a number the club cannot answer',
      (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final s = AppState.I;
    final mine = s.club!.id;
    final other = s.clubs.firstWhere((c) => c.id != mine);
    final player = other.players.first;

    await t.pumpWidget(_wrap(PlayerScreen(player: player)));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('عرض').first);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    expect(find.text('العرض بتاعك'), findsOneWidget);

    // The box opens on the player's value, so it can send straight away.

    // An empty box is not an offer: the button goes quiet and stays put.
    await t.enterText(find.byType(TextField).first, '');
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('ابعت'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('العرض بتاعك'), findsOneWidget,
        reason: 'an empty offer must not close the box');
    expect(t.takeException(), isNull);

    // A real number sends it and the box closes.
    await t.enterText(find.byType(TextField).first, '5000000');
    await t.pump(const Duration(milliseconds: 200));

    // Held down, the button answers the finger. The press is released as a
    // cancel so the frame can be taken without sending the offer.
    final press = await t.startGesture(t.getCenter(find.text('ابعت')));
    await t.pump(const Duration(milliseconds: 150));
    await press.cancel();
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('ابعت'));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.text('العرض بتاعك'), findsNothing);
  });
}
