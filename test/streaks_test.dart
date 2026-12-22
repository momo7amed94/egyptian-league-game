import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egypt_engine/engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> ready() async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.playerAssists.clear();
    return s;
  }

  MatchResult match(
    Fixture f, {
    required int myGoals,
    required int theirGoals,
    List<String> scorers = const [],
  }) {
    final me = AppState.I.club!.id;
    final iAmHome = f.homeId == me;
    final events = <MatchEvent>[
      for (final id in scorers)
        MatchEvent(20, 'goal', me, 'هدف', 'Goal', playerId: id),
    ];
    return MatchResult(
      homeId: f.homeId,
      awayId: f.awayId,
      homeGoals: iAmHome ? myGoals : theirGoals,
      awayGoals: iAmHome ? theirGoals : myGoals,
      homePossession: 50,
      homeShots: 10,
      awayShots: 10,
      homeOnTarget: 4,
      awayOnTarget: 4,
      events: events,
      motmAr: '',
      motmEn: '',
    );
  }

  test('the runs are read from the matches, not stored anywhere', () async {
    final s = await ready();
    final me = s.club!;
    final mine = s.schedule
        .where((f) => f.homeId == me.id || f.awayId == me.id)
        .take(3)
        .toList();
    expect(mine, hasLength(3));
    final a = me.players[0].id;
    final b = me.players[1].id;

    // round 1: 2-0, A twice — clean sheet, scoring
    s.results[mine[0].id] = match(mine[0], myGoals: 2, theirGoals: 0, scorers: [a, a]);
    expect(s.cleanSheetStreak, 1);
    expect(s.scoringStreak, 1);
    expect(s.streaks.first.current, 1);
    expect(s.streaks.first.goals, 2);

    // round 2: 1-1, A scores again — scoring run of two, clean sheet broken
    s.results[mine[1].id] = match(mine[1], myGoals: 1, theirGoals: 1, scorers: [a]);
    expect(s.scoringStreak, 2);
    expect(s.bestScoringStreak, 2);
    expect(s.cleanSheetStreak, 0);
    expect(s.bestCleanSheetStreak, 1);
    expect(s.streaks.first.playerId, a);
    expect(s.streaks.first.current, 2);
    expect(s.streaks.first.best, 2);

    // round 3: 0-0 — A did not score, so his run is over; the club scored none
    s.results[mine[2].id] = match(mine[2], myGoals: 0, theirGoals: 0);
    expect(s.scoringStreak, 0);
    expect(s.bestScoringStreak, 2);
    expect(s.cleanSheetStreak, 1);
    expect(s.bestCleanSheetStreak, 1);
    final aRow = s.streaks.firstWhere((x) => x.playerId == a);
    expect(aRow.current, 0);
    expect(aRow.best, 2);
    expect(aRow.goals, 3);

    // B never scored: he is not in the list at all
    expect(s.streaks.any((x) => x.playerId == b), isFalse);
  });

  test('the best passers sit beside the streaks, most assists first', () async {
    final s = await ready();
    final me = s.club!;
    s.playerAssists[me.players[0].id] = 3;
    s.playerAssists[me.players[1].id] = 7;
    s.playerAssists[me.players[2].id] = 0;
    final leaders = s.assistLeaders;
    expect(leaders, hasLength(2)); // a zero is not a leader
    expect(leaders.first.playerId, me.players[1].id);
    expect(leaders.first.assists, 7);
    expect(leaders[1].assists, 3);
  });

  test('a club that has not played yet has no runs at all', () async {
    final s = await ready();
    expect(s.cleanSheetStreak, 0);
    expect(s.scoringStreak, 0);
    expect(s.bestCleanSheetStreak, 0);
    expect(s.bestScoringStreak, 0);
    expect(s.streaks, isEmpty);
  });
}
