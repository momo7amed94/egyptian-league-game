import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/market/market_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppState.I.loadDemo();
  });

  testWidgets('market filters narrow the list and count themselves', (t) async {
    final c = AppState.I.clubById(57439);
    if (c != null) AppState.I.club = c;
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const MarketScreen()));
    await t.pump(const Duration(milliseconds: 200));

    int shown() {
      final chip = find.textContaining('لاعب').evaluate().first.widget as Text;
      final digits = RegExp(r'\d+').firstMatch(chip.data ?? '')?.group(0) ?? '0';
      return int.parse(digits);
    }

    final before = shown();
    expect(before, greaterThan(100));

    // open the filter sheet and ask for 80+ only
    await t.tap(find.text('فلاتر'));
    await t.pumpAndSettle();
    await t.tap(
      find.ancestor(of: find.text('80+'), matching: find.byType(InkWell)).last,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('تم'));
    await t.pumpAndSettle();

    final after = shown();
    expect(after, lessThan(before));
    expect(after, greaterThan(0));
    expect(find.textContaining('فلاتر (1)'), findsOneWidget);
  });
}
