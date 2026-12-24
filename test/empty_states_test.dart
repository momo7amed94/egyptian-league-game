import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/market/offers_screen.dart';
import 'package:egyptleague/features/extra/league_chat_screen.dart';
import 'package:egyptleague/features/extra/managers_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final s = AppState.I;
    await s.loadDemo();
    s.offers.clear();
  });

  testWidgets('an empty offer list says what will appear there', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const OffersScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('مفيش عروض على لاعيبتك دلوقتي'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('an empty league chat explains itself', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const LeagueChatScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('أول ما مدير يكتب هنا'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the managers screen names the list for what it holds',
      (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const ManagersScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('الأندية اللي معاها مدير'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
