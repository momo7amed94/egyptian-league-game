import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egypt_engine/engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> ready() async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.playerYellows.clear();
    s.playerReds.clear();
    s.recentDeals.clear();
    return s;
  }

  MatchResult match(Fixture f, {required int myGoals, required int theirGoals}) {
    final me = AppState.I.club!.id;
    final iAmHome = f.homeId == me;
    return MatchResult(
      homeId: f.homeId,
      awayId: f.awayId,
      homeGoals: iAmHome ? myGoals : theirGoals,
      awayGoals: iAmHome ? theirGoals : myGoals,
      homePossession: 50,
      homeShots: 8,
      awayShots: 8,
      homeOnTarget: 3,
      awayOnTarget: 3,
      events: const [],
      motmAr: '',
      motmEn: '',
    );
  }

  test('every number card has a real number behind it', () async {
    final s = await ready();
    final me = s.club!;
    final mine = s.schedule
        .where((f) => f.homeId == me.id || f.awayId == me.id)
        .take(4)
        .toList();
    expect(mine, hasLength(4));
    s.results[mine[0].id] = match(mine[0], myGoals: 2, theirGoals: 0);
    s.results[mine[1].id] = match(mine[1], myGoals: 1, theirGoals: 1);
    s.results[mine[2].id] = match(mine[2], myGoals: 0, theirGoals: 3);
    s.results[mine[3].id] = match(mine[3], myGoals: 4, theirGoals: 1);
    s.playerYellows[me.players[0].id] = 3;
    s.playerReds[me.players[1].id] = 1;
    s.recentDeals.addAll([
      const TransferDeal(
        playerId: 'x',
        amount: 1000000,
        fromClubId: 1,
        toClubId: 2,
        round: 3,
      ),
      const TransferDeal(
        playerId: 'y',
        amount: 3000000,
        fromClubId: 2,
        toClubId: 3,
        round: 4,
      ),
    ]);

    final n = s.seasonNumbers;
    expect(n.transferLimit, AppState.maxAsks);
    expect(n.squadLimit, AppState.maxSquad);
    expect(n.availableMoney, s.availableMoney);
    expect(n.deals, 2);
    expect(n.averageTransferFee, 2000000);
    expect(n.matches, 4);
    expect(n.goals, 2 + 1 + 0 + 4);
    expect(n.goalsAgainst, 0 + 1 + 3 + 1);
    expect(n.cards, 4);
    expect(n.goalsPerMatch, closeTo(7 / 4, 0.0001));
    // home and away are separate records, and they add up to the whole
    expect(n.home.played + n.away.played, 4);
    expect(n.home.goalsFor + n.away.goalsFor, n.goals);
    for (final r in [n.home, n.away]) {
      expect(r.won + r.drawn + r.lost, r.played);
      expect(r.points, r.won * 3 + r.drawn);
    }
  });

  test('a season that has not started shows zeroes, not guesses', () async {
    final s = await ready();
    final n = s.seasonNumbers;
    expect(n.matches, 0);
    expect(n.goals, 0);
    expect(n.cards, 0);
    expect(n.deals, 0);
    expect(n.averageTransferFee, 0);
    expect(n.goalsPerMatch, 0);
    expect(n.home.played, 0);
    expect(n.away.played, 0);
  });
}
