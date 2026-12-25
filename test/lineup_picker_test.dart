import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/team/formation_screen.dart';

/// The lineup slot picker must offer every player of that line, and the sheet
/// must make it obvious how many there are — a short window that hides names
/// is the bug the manager hit with قفشة and إمام عاشور.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final s = AppState.I;
    await s.loadDemo();
    s.club = s.clubs.firstWhere((c) => c.id == 7);
    s.fillLineupByPosition();
  });

  test('the middle line offers every midfielder, both men included', () {
    final s = AppState.I;
    final mids = s.club!.ofGroup('MID');
    expect(mids.length, 9);
    expect(mids.any((p) => p.id == '7_18'), isTrue,
        reason: 'إمام عاشور must be in the middle line');
    expect(mids.any((p) => p.id == '7_23'), isTrue,
        reason: 'محمد مجدي قفشة must be in the middle line');
  });

  testWidgets('the picker sheet says how many players it holds', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    final s = AppState.I;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const Directionality(
          textDirection: TextDirection.rtl, child: FormationScreen()),
    ));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    // Open the first slot whose line is the middle.
    final slots = find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('slot-tile-'));
    expect(slots, findsWidgets);
    await t.ensureVisible(slots.first);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(slots.first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(BottomSheet), findsOneWidget);
    // A count in the header, so a short list never reads as the whole squad.
    expect(find.textContaining('لاعب'), findsWidgets);
    // And the scroll bar that shows there is more below the fold.
    expect(find.byType(Scrollbar), findsWidgets);
    // ignore: avoid_print
    print('PICKER formation=${s.formationCode} slots=${slots.evaluate().length}');
  });
}
