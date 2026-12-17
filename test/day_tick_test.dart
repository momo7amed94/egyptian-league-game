import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/engine/engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('training and building move on every day, before any match is played', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.seasonStart = DateTime.now();
    s.lastTickDayNo = 0;
    s.progress.clear();
    s.devPoints = 0;
    s.trainingLevel = 0;
    s.trainingBuildDays = 0;
    s.budget = 50000000;
    expect(s.startUpgrade('training'), isNull);
    // two calendar days pass with no match played at all
    s.seasonStart = DateTime.now().subtract(const Duration(days: 2));
    s.syncToNow();
    expect(s.devPoints, greaterThanOrEqualTo(2));
    expect(s.progress.values.any((v) => v > 0), isTrue);
    expect(s.trainingLevel, 1);
  });

  test('foreign signings land in the market every few rounds', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.foreignPlayers.clear();
    s.market.clear();
    s.currentRound = AppState.foreignEveryRounds + 1;
    s.lastForeignRound = 0;
    s.lastTickDayNo = 0;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 1));
    s.syncToNow();
    expect(s.foreignPlayers, isNotEmpty);
    // a fresh wave lands at the end of a day tick, so it is in the market
    // right after that tick and no later tick can have removed it yet
    s.lastForeignRound = 0;
    s.lastTickDayNo = 0;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 2));
    s.syncToNow();
    expect(s.foreignPlayers, isNotEmpty);
    expect(s.market.where((l) => l.clubId == -2), isNotEmpty);
    for (final id in s.foreignPlayers.keys) {
      expect(s.playerById(id), isNotNull);
    }
  });

  test('the timeline carries attacks and tackles and ends at full time', () {
    List<PlayerPick> xi(int rating) => List.generate(
        11,
        (i) => PlayerPick('p$i', 'لاعب$i', 'Player$i',
            i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')), rating));
    var attacks = 0;
    var tackles = 0;
    for (var round = 1; round <= 20; round++) {
      final r = simulateMatch(
        home: const TeamSetup(
            clubId: 1, nameAr: 'أ', nameEn: 'A', squadRating: 75, xiRating: 75),
        away: const TeamSetup(
            clubId: 2, nameAr: 'ب', nameEn: 'B', squadRating: 75, xiRating: 75),
        round: round,
        homeSquad: xi(75),
        awaySquad: xi(75),
      );
      attacks += r.events.where((e) => e.type == 'attack').length;
      tackles += r.events.where((e) => e.type == 'tackle').length;
      expect(r.events.first.type, 'kickoff');
      expect(r.events.last.type, 'fulltime');
    }
    expect(attacks, greaterThan(100));
    expect(tackles, greaterThan(50));
  });

  test('the manager always plays the opening round', () async {
    final s = AppState.I;
    await s.loadDemo();
    final c = s.club!;
    s.currentRound = 1;
    expect(s.myFixture, isNotNull,
        reason: 'round one must always have a fixture for the manager');
    // the bye is still there, just later in the season
    final rounds = s.schedule.map((f) => f.round).toSet().toList()..sort();
    var rests = 0;
    for (final r in rounds) {
      final plays = s.schedule.any((f) =>
          f.round == r && (f.homeId == c.id || f.awayId == c.id));
      if (!plays) rests++;
    }
    expect(rests, 1, reason: 'a single round of 21 clubs gives every side one rest day');
  });

  test('a generated foreign signing is priced like the league', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.foreignPlayers.clear();
    s.market.clear();
    s.currentRound = AppState.foreignEveryRounds + 1;
    s.lastForeignRound = 0;
    s.lastTickDayNo = 0;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 4));
    s.syncToNow();
    expect(s.foreignPlayers, isNotEmpty);
    for (final p in s.foreignPlayers.values) {
      final mine = s.marketValue(p);
      final peers = <int>[];
      for (final c in s.clubs) {
        for (final q in c.players) {
          if (q.grp != p.grp) continue;
          if (((q.rating ?? 50) - (p.rating ?? 50)).abs() > 3) continue;
          peers.add(s.marketValue(q));
        }
      }
      if (peers.isEmpty) continue;
      peers.sort();
      final median = peers[peers.length ~/ 2];
      expect(mine, lessThanOrEqualTo((median * 1.6).round()));
      expect(mine, greaterThanOrEqualTo((median * 0.5).round()));
    }
  });
}
