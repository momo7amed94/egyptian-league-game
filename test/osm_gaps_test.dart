import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/legends.dart';

TeamSetup setup(int id, double rating) => TeamSetup(
      clubId: id,
      nameAr: 'نادي $id',
      nameEn: 'Club $id',
      squadRating: rating,
      xiRating: rating,
      human: true,
    );

List<PlayerPick> squadOf(String prefix) => [
      for (var i = 0; i < 11; i++)
        PlayerPick('$prefix$i', '$prefix ع$i', '$prefix p$i',
            i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')),
            70 + i % 5),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('A1 the report has possession, shots, corners and a three-zone split', () {
    final home = setup(1, 82);
    final away = setup(2, 76);
    final r = simulateMatch(
      home: home,
      away: away,
      round: 3,
      homeSquad: squadOf('h'),
      awaySquad: squadOf('a'),
    );
    expect(r.homePossession + (100 - r.homePossession), 100);
    expect(r.homePossession, inInclusiveRange(28, 72));
    expect(r.homeShots, greaterThanOrEqualTo(r.homeGoals));
    expect(r.awayShots, greaterThanOrEqualTo(r.awayGoals));
    expect(r.homeOnTarget, lessThanOrEqualTo(r.homeShots));
    expect(r.awayOnTarget, lessThanOrEqualTo(r.awayShots));
    expect(r.homeCorners, greaterThanOrEqualTo(0));
    expect(r.awayCorners, greaterThanOrEqualTo(0));
    for (final z in [r.homeZones, r.awayZones]) {
      expect(z.length, 3);
      expect(z[0] + z[1] + z[2], 100, reason: 'the three zones must cover the pitch');
      expect(z.every((v) => v > 0), isTrue);
    }
  });

  test('A2 every starter gets a rating out of ten', () {
    final r = simulateMatch(
      home: setup(1, 80),
      away: setup(2, 79),
      round: 7,
      homeSquad: squadOf('h'),
      awaySquad: squadOf('a'),
    );
    expect(r.ratings.length, 22);
    for (final v in r.ratings.values) {
      expect(v, inInclusiveRange(4.0, 10.0));
    }
    // the men who scored are rated above the base
    for (final e in r.events.where((e) => e.type == 'goal')) {
      final id = e.playerId;
      if (id == null) continue;
      expect(r.ratings[id], greaterThan(6.2));
    }
  });

  test('A3 the analyst line follows the numbers', () {
    final win = punditLine(
        arabic: true, possession: 40, goalsFor: 2, goalsAgainst: 0, shots: 6, onTarget: 4);
    final lose = punditLine(
        arabic: true, possession: 62, goalsFor: 0, goalsAgainst: 1, shots: 12, onTarget: 3);
    final draw = punditLine(
        arabic: true, possession: 55, goalsFor: 1, goalsAgainst: 1, shots: 9, onTarget: 4);
    expect(win, isNotEmpty);
    expect(lose, isNotEmpty);
    expect(draw, isNotEmpty);
    expect({win, lose, draw}.length, 3, reason: 'each case must read differently');
    expect(punditLine(
            arabic: false, possession: 30, goalsFor: 1, goalsAgainst: 0, shots: 4, onTarget: 2),
        isNotEmpty);
  });

  test('A4 the lineup picker lists the strongest first', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    for (final g in ['GK', 'DEF', 'MID', 'FWD']) {
      final pool = club.ofGroup(g);
      for (var i = 1; i < pool.length; i++) {
        expect((pool[i - 1].rating ?? 0), greaterThanOrEqualTo(pool[i].rating ?? 0));
      }
    }
  });

  test('A5 the season average rating is kept per player', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.ratingSum.clear();
    s.ratingGames.clear();
    final id = s.club!.players.first.id;
    expect(s.averageRating(id), isNull);
    s.ratingSum[id] = 15.0;
    s.ratingGames[id] = 2;
    expect(s.averageRating(id), 7.5);
    s.ratingSum[id] = 22.0;
    s.ratingGames[id] = 3;
    expect(s.averageRating(id)!.toStringAsFixed(1), '7.3');
  });

  test('B1 the scout takes six criteria and a blank one is ignored', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 90000000;
    s.scoutEndsAt = null;
    expect(s.sendScout(group: 'FWD', minRating: 70, maxAge: 25), isNull);
    expect(s.scoutIds, isNotEmpty);
    for (final id in s.scoutIds) {
      final p = s.playerById(id)!;
      expect(p.grp, 'FWD');
      expect(p.rating! >= 70, isTrue);
      expect(p.age! <= 25, isTrue);
    }
    // a blank criterion does not narrow anything
    s.scoutEndsAt = null;
    s.scoutIds.clear();
    s.currentRound++; // one run a round
    expect(s.sendScout(group: 'ALL', minRating: 60, nat: 'ALL'), isNull);
    expect(s.scoutIds.length, 3);
  });

  test('B2 a scouted player also lands on the public transfer list', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 90000000;
    s.scoutEndsAt = null;
    s.scoutIds.clear();
    s.market.clear();
    s.currentRound++; // one run a round
    expect(s.sendScout(group: 'MID', minRating: 65), isNull);
    expect(s.scoutIds, isNotEmpty);
    for (final id in s.scoutIds) {
      expect(s.market.any((l) => l.playerId == id), isTrue,
          reason: 'a scouted player must be visible to the rest of the league');
    }
  });

  test('D34 legends drop into the buying list every few rounds, never twice', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.market.clear();
    s.legendSeen.clear();
    s.legendDropRound = 0;
    s.seasonStart = DateTime(2026, 12, 1);
    s.currentRound = 1;
    s.dropLegendsIfDue();
    expect(s.market.where((l) => l.playerId.startsWith('legend')), isEmpty,
        reason: 'round 0 has no drop');
    s.currentRound = 5; // four rounds played
    s.dropLegendsIfDue();
    final first = s.market.where((l) => l.playerId.startsWith('legend')).toList();
    expect(first.length, inInclusiveRange(LegendPool.minGroup, LegendPool.maxGroup));
    s.dropLegendsIfDue(); // same round again: no second drop
    expect(s.market.where((l) => l.playerId.startsWith('legend')).length,
        first.length);
    s.currentRound = 9;
    s.dropLegendsIfDue();
    final all = s.market.where((l) => l.playerId.startsWith('legend')).toList();
    expect(all.length, inInclusiveRange(
        LegendPool.minGroup * 2, LegendPool.maxGroup * 2));
    final ids = all.map((l) => l.playerId).toSet();
    expect(ids.length, all.length, reason: 'a legend must not appear twice');
    for (final l in all) {
      final p = s.playerById(l.playerId)!;
      expect(l.price, s.marketValue(p) + LegendPool.priceSurcharge);
      expect(p.age, isNotNull);
      expect(p.rating, inInclusiveRange(70, 99));
    }
  });

  test('D34 the legends pool is the sourced list: 40 men, real ages', () async {
    expect(LegendPool.all.length, 40);
    final salah = LegendPool.all.firstWhere((p) => p.ar.contains('صلاح'));
    expect(salah.age, 19, reason: 'his Egyptian spell, not his current age');
    final hossam = LegendPool.all.firstWhere((p) => p.ar.contains('حسام حسن'));
    expect(hossam.rating, 93);
    expect(hossam.age, 30);
    final ids = LegendPool.all.map((p) => p.id).toSet();
    expect(ids.length, 40);
  });

  test('C6 every cup round a club goes through pays, and the final pays half the gate',
      () {
    expect(AppState.cupReward(0), AppState.cupRoundRewards[0]);
    expect(AppState.cupReward(3), AppState.cupRoundRewards[3]);
    expect(AppState.cupReward(4), 0, reason: 'the trophy money is separate');
    expect(AppState.cupReward(4, sponsorHalf: 900000), 900000);
    for (var i = 1; i < AppState.cupRoundRewards.length; i++) {
      expect(AppState.cupRoundRewards[i],
          greaterThan(AppState.cupRoundRewards[i - 1]),
          reason: 'later rounds must be worth more');
    }
  });

  test('C7 the season pays the title and the board target at the end', () {
    expect(
        AppState.seasonBonus(
            myId: 7, championId: 7, myPosition: 1, target: 4),
        AppState.leagueTitleBonus + AppState.boardTargetBonus);
    expect(
        AppState.seasonBonus(
            myId: 7, championId: 3, myPosition: 3, target: 4),
        AppState.boardTargetBonus);
    expect(
        AppState.seasonBonus(
            myId: 7, championId: 3, myPosition: 9, target: 4),
        0,
        reason: 'missing the target pays nothing');
  });
}
