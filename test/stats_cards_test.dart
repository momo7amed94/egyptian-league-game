import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/fmt.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/stats/league_tabs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppState.I.loadDemo();
  });

  /// The numbers tab, inside the same scrolling body the statistics screen
  /// gives it.
  Widget numbersPage() => MaterialApp(
    theme: buildTheme(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          children: const [LeagueTabs(initialTab: 9)],
        ),
      ),
    ),
  );

  testWidgets('the numbers tab carries the free money and the transfer limit',
      (t) async {
    final s = AppState.I;
    await t.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(numbersPage());
    await t.pump(const Duration(milliseconds: 300));

    expect(find.text('الأموال المتاحة'), findsOneWidget);
    expect(find.text(egpShort(s.availableMoney)), findsWidgets);
    expect(find.text('حد الانتقالات'), findsOneWidget);
    expect(find.text('${s.myAsks.length} من ${AppState.maxAsks}'),
        findsOneWidget);
    // the free money is the whole balance: an open offer reserves nothing
    expect(s.availableMoney, s.budget);
    expect(s.reservedMoney, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('the limit card counts the listed players, not the word players',
      (t) async {
    final s = AppState.I;
    await t.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(numbersPage());
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('لاعيبة'), findsNothing);
    expect(find.textContaining('لاعبين'), findsNothing);
  });

  for (final size in const [Size(844, 390), Size(1280, 900)]) {
    testWidgets(
        'the numbers cards fit at ${size.width.toInt()}x${size.height.toInt()}',
        (t) async {
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(numbersPage());
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('حد الانتقالات'), findsOneWidget);
      expect(find.text('الأموال المتاحة'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
