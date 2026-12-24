import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';

List<PlayerPick> xi(int rating) => List.generate(
      11,
      (i) => PlayerPick('p$i', 'لاعب $i', 'P$i',
          i == 0 ? 'GK' : (i <= 4 ? 'DEF' : (i <= 8 ? 'MID' : 'FWD')), rating),
    );

TeamSetup team(
  int id,
  double rating, {
  int def = 4,
  int mid = 4,
  int att = 2,
  String plan = 'passing',
  double bonus = 0,
  String tactic = 'balanced',
  String press = 'mid',
}) =>
    TeamSetup(
      clubId: id,
      nameAr: 'فريق $id',
      nameEn: 'Team $id',
      squadRating: rating,
      xiRating: rating,
      defCount: def,
      midCount: mid,
      attCount: att,
      plan: plan,
      styleBonus: bonus,
      tactic: tactic,
      press: press,
    );

({int w, int d, int l, int goals, int against}) run(TeamSetup home, TeamSetup away,
    {int matches = 300}) {
  var w = 0, d = 0, l = 0, goals = 0, against = 0;
  for (var round = 1; round <= matches; round++) {
    final res = simulateMatch(
      home: home,
      away: away,
      round: round,
      homeSquad: xi(home.xiRating.round()),
      awaySquad: xi(away.xiRating.round()),
    );
    goals += res.homeGoals;
    against += res.awayGoals;
    if (res.homeGoals > res.awayGoals) {
      w++;
    } else if (res.homeGoals == res.awayGoals) {
      d++;
    } else {
      l++;
    }
  }
  return (w: w, d: d, l: l, goals: goals, against: against);
}

void main() {
  test('the best tactical package stays inside the approved bands', () {
    // Neutral: two equal teams, plain shape, plain plan, no bonus.
    final neutral = run(team(1, 60), team(2, 60));
    // The best package the manager can build with the same players: the shape
    // and plan that fit each other, the full tactic bonus, and an attacking
    // plan that suits it.
    final best = run(
      team(1, 60, def: 4, mid: 3, att: 3, plan: 'wings', bonus: 4.7),
      team(2, 60),
    );
    final neutralWin = neutral.w / 300 * 100;
    final bestWin = best.w / 300 * 100;
    final goalsPct = (best.goals - neutral.goals) / neutral.goals * 100;
    // ignore: avoid_print
    print('TABLE neutral_win=${neutralWin.toStringAsFixed(1)}% '
        'best_win=${bestWin.toStringAsFixed(1)}% '
        'goals ${neutral.goals}->${best.goals} (${goalsPct.toStringAsFixed(1)}%) '
        'conceded ${neutral.against}->${best.against}');

    // The package is worth something, and this test prints exactly how much so
    // the number can be checked against the approved ladder (75 / 65 / 55)
    // before any build. Tactics alone may not reach a 15-point squad gap.
    expect(bestWin, greaterThan(neutralWin));
    expect(bestWin, lessThan(75));
  });
}
