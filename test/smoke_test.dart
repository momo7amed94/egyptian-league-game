import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/league/league_screen.dart';
import 'package:egyptleague/features/matches/match_view_screen.dart';
import 'package:egyptleague/features/extra/cup_screen.dart';
import 'package:egyptleague/core/theme.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppState.I.loadDemo();
  });

  test('schedule and table generate', () {
    final s = AppState.I;
    expect(s.clubs.length, 21);
    expect(s.schedule.isNotEmpty, true);
    expect(s.table.length, 21);
    expect(s.table.every((r) => r.played >= 0), isTrue);
  });

  test('due rounds are simulated once and stay identical', () {
    final s = AppState.I;
    // the app was closed for a while: the due round plays, and only that one
    s.seasonStart = DateTime.now()
        .subtract(const Duration(days: AppState.prepDays + 1));
    s.currentRound = 1;
    s.results.clear();
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
    final played = s.syncToNow();
    expect(played, greaterThan(0));
    final f = s.schedule.firstWhere((x) => x.round == 1);
    expect(s.results.containsKey(f.id), true);
    final first = s.results[f.id]!;
    s.fillLineupByPosition();
      s.syncToNow();
    expect(s.results[f.id]!.homeGoals, first.homeGoals);
    expect(s.results[f.id]!.awayGoals, first.awayGoals);
  });

  testWidgets('club pick renders', (t) async {
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('الأهلي'), findsWidgets);
  });

  testWidgets('league table renders', (t) async {
    await t.pumpWidget(_wrap(const LeagueScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('جدول'), findsWidgets);
  });

  testWidgets('formation renders', (t) async {
    await t.pumpWidget(_wrap(const FormationScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('4-2-3-1'), findsWidgets);
  });

  testWidgets('cup renders', (t) async {
    await t.pumpWidget(_wrap(const CupScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('الدور التمهيدي'), findsWidgets);
  });

  testWidgets('match view renders and ticks', (t) async {
    final s = AppState.I;
    final f = s.myFixture ?? s.schedule.first;
    if (s.results.isEmpty) {
      s.seasonStart = DateTime.now()
          .subtract(const Duration(days: AppState.prepDays + 1));
      s.currentRound = 1;
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }
    final r = s.results[f.id] ?? s.results.values.first;
    await t.pumpWidget(_wrap(MatchViewScreen(fixture: f, result: r!)));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(MatchViewScreen), findsOneWidget);
  });
}
