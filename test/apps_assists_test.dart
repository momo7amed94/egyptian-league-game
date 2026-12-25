import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egypt_engine/engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MatchResult match(
    Fixture f, {
    required int myGoals,
    required int theirGoals,
    List<MatchEvent> extra = const [],
    List<String> scorers = const [],
  }) {
    final me = AppState.I.club!.id;
    final iAmHome = f.homeId == me;
    return MatchResult(
      homeId: f.homeId,
      awayId: f.awayId,
      homeGoals: iAmHome ? myGoals : theirGoals,
      awayGoals: iAmHome ? theirGoals : myGoals,
      homePossession: 50,
      homeShots: 9,
      awayShots: 9,
      homeOnTarget: 4,
      awayOnTarget: 4,
      events: [
        for (final id in scorers)
          MatchEvent(20, 'goal', me, 'هدف', 'Goal', playerId: id),
        ...extra,
      ],
      motmAr: '',
      motmEn: '',
    );
  }

  test('a substitute gets an appearance, a man on the bench does not', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.playerApps.clear();
    s.fillLineupByPosition();
    final me = s.club!;
    final starters = s.startingXI.map((p) => p.id).toSet();
    final bench = me.players.firstWhere((p) => !starters.contains(p.id));

    final f = s.schedule.firstWhere((x) => x.homeId == me.id || x.awayId == me.id);
    s.results[f.id] = match(
      f,
      myGoals: 1,
      theirGoals: 0,
      scorers: [s.startingXI.first.id],
      extra: [
        MatchEvent(60, 'sub', me.id, 'تبديل', 'Sub', playerId: bench.id),
      ],
    );
    s.countMatchInto(
      s.results.values.last,
      starters: s.startingXI.map((p) => p.id).toSet(),
    );

    for (final id in starters) {
      expect(s.playerApps[id], 1, reason: 'starter $id');
    }
    expect(s.playerApps[bench.id], 1, reason: 'the man who came on');
    // nobody else in the squad has an appearance
    final unused = me.players.where(
      (p) => !starters.contains(p.id) && p.id != bench.id,
    );
    for (final p in unused) {
      expect(s.playerApps[p.id] ?? 0, 0, reason: 'unused ${p.id}');
    }
  });

  test('an assist goes to a teammate, once per goal, never to the scorer',
      () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.playerAssists.clear();
    s.fillLineupByPosition();
    final me = s.club!;
    final scorer = s.startingXI.first.id;
    final f = s.schedule.firstWhere((x) => x.homeId == me.id || x.awayId == me.id);
    s.results[f.id] = match(
      f,
      myGoals: 1,
      theirGoals: 0,
      scorers: [scorer],
    );
    s.countMatchInto(
      s.results.values.last,
      starters: s.startingXI.map((p) => p.id).toSet(),
    );

    final assists = s.playerAssists.values.fold<int>(0, (a, b) => a + b);
    expect(assists, 1, reason: 'one goal, one assist');
    expect(s.playerAssists.containsKey(scorer), isFalse);
    // the assist went to a starter, not to somebody who was not playing
    final helper = s.playerAssists.keys.first;
    expect(s.startingXI.any((p) => p.id == helper), isTrue);
  });

  test('two goals in one match give two assists, not one doubled', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.playerAssists.clear();
    s.fillLineupByPosition();
    final me = s.club!;
    final a = s.startingXI[0].id;
    final b = s.startingXI[1].id;
    final f = s.schedule.firstWhere((x) => x.homeId == me.id || x.awayId == me.id);
    s.results[f.id] = match(
      f,
      myGoals: 2,
      theirGoals: 0,
      scorers: [a, b],
    );
    s.countMatchInto(
      s.results.values.last,
      starters: s.startingXI.map((p) => p.id).toSet(),
    );
    final total = s.playerAssists.values.fold<int>(0, (x, y) => x + y);
    expect(total, 2);
    // one assist per goal: a player may assist the other scorer's goal, but no
    // one can collect more than one assist from these two goals
    expect(s.playerAssists[a] ?? 0, lessThanOrEqualTo(1));
    expect(s.playerAssists[b] ?? 0, lessThanOrEqualTo(1));
    expect(s.playerAssists.values.every((v) => v == 1), isTrue);
  });

  test('appearances add up across rounds and never double count', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.playerApps.clear();
    s.fillLineupByPosition();
    final me = s.club!;
    final mine = s.schedule
        .where((x) => x.homeId == me.id || x.awayId == me.id)
        .take(3)
        .toList();
    final starter = s.startingXI.first.id;
    for (final f in mine) {
      final res = match(f, myGoals: 0, theirGoals: 0);
      s.results[f.id] = res;
      s.countMatchInto(res, starters: s.startingXI.map((p) => p.id).toSet());
    }
    expect(s.playerApps[starter], 3);
  });
}
