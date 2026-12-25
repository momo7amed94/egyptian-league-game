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

  test('each slot line offers only its own line', () {
    final s = AppState.I;
    final club = s.club!;
    const expected = {'GK': 3, 'DEF': 12, 'MID': 9, 'FWD': 13};
    for (final entry in expected.entries) {
      final pool = club.ofGroup(entry.key);
      expect(pool.length, entry.value,
          reason: '${entry.key} should offer ${entry.value} players');
      expect(pool.every((p) => p.grp == entry.key), isTrue,
          reason: '${entry.key} pool must hold no other line');
      // A line never leaks the men of another line.
      for (final other in expected.keys.where((g) => g != entry.key)) {
        final leaked = pool.where((p) => p.grp == other).map((p) => p.ar);
        expect(leaked, isEmpty,
            reason: '${entry.key} pool leaked ${other}: ${leaked.toList()}');
      }
    }
    final mids = club.ofGroup('MID');
    expect(mids.any((p) => p.id == '7_18'), isTrue,
        reason: 'إمام عاشور must be in the middle line');
    expect(mids.any((p) => p.id == '7_23'), isTrue,
        reason: 'محمد مجدي قفشة must be in the middle line');
    // Names of the forward line, to prove the filter is by line not by order.
    final fwds = club.ofGroup('FWD').map((p) => p.ar).toList();
    // ignore: avoid_print
    print('LINES GK=${club.ofGroup('GK').length} DEF=${club.ofGroup('DEF').length} '
        'MID=${mids.length} FWD=${fwds.length} fwd_names=$fwds');
  });

  test('every club in the league offers each line on its own', () {
    final s = AppState.I;
    expect(s.clubs.length, 20);
    final rows = <String>[];
    for (final club in s.clubs) {
      final counts = <String, int>{};
      for (final g in const ['GK', 'DEF', 'MID', 'FWD']) {
        final pool = club.ofGroup(g);
        counts[g] = pool.length;
        // The line is never empty and never holds another line's men.
        expect(pool, isNotEmpty,
            reason: '${club.name(true)} offers nobody for $g');
        expect(pool.every((p) => p.grp == g), isTrue,
            reason: '${club.name(true)} $g pool holds another line');
        expect(pool.map((p) => p.id).toSet().length, pool.length,
            reason: '${club.name(true)} $g pool repeats a player');
        // Nothing from the squad is lost: the four lines add up to the squad.
      }
      expect(counts.values.reduce((a, b) => a + b), club.players.length,
          reason: '${club.name(true)}: the lines must cover the whole squad');
      rows.add('${club.name(true)}|${counts['GK']}|${counts['DEF']}|'
          '${counts['MID']}|${counts['FWD']}|${club.players.length}');
    }
    // ignore: avoid_print
    print('LINES_TABLE club|GK|DEF|MID|FWD|all');
    for (final r in rows) {
      // ignore: avoid_print
      print('LINES_ROW $r');
    }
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
