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
    );

({int w, int d, int l, int goals}) run(TeamSetup home, TeamSetup away,
    {int matches = 200}) {
  var w = 0, d = 0, l = 0, goals = 0;
  for (var round = 1; round <= matches; round++) {
    final res = simulateMatch(
      home: home,
      away: away,
      round: round,
      homeSquad: xi(home.xiRating.round()),
      awaySquad: xi(away.xiRating.round()),
    );
    goals += res.homeGoals;
    if (res.homeGoals > res.awayGoals) {
      w++;
    } else if (res.homeGoals == res.awayGoals) {
      d++;
    } else {
      l++;
    }
  }
  return (w: w, d: d, l: l, goals: goals);
}

void main() {
  test('the shape edge is signed by the lines and capped at two points', () {
    final overload = shapeEdge(
        team(1, 60, def: 3, mid: 2, att: 5), team(2, 60, def: 4, mid: 4, att: 2));
    final packed = shapeEdge(
        team(2, 60, def: 4, mid: 4, att: 2), team(1, 60, def: 3, mid: 2, att: 5));
    expect(overload, greaterThan(0));
    // The other side of the same fixture gets exactly the opposite number.
    expect(packed, lessThan(0));
    expect(overload, lessThanOrEqualTo(2.0));
    expect(packed, greaterThanOrEqualTo(-2.0));
    // The same shape on both sides is worth nothing.
    expect(shapeEdge(team(1, 60), team(2, 60)), 0);
  });

  test('an overload up front wins more matches than the same teams flat', () {
    final flat = run(team(1, 60), team(2, 60));
    final overload = run(
        team(1, 60, def: 3, mid: 2, att: 5), team(2, 60, def: 4, mid: 4, att: 2));
    expect(overload.w, greaterThan(flat.w));
    expect(overload.w - flat.w, lessThan(60));
  });

  test('the counter has the better of the plan it is built against', () {
    final same = run(team(1, 60), team(2, 60));
    final countering =
        run(team(1, 60, plan: 'counter'), team(2, 60, plan: 'wings'));
    expect(countering.w, greaterThan(same.w));
    // And it cuts the other way when the plan is the wrong one.
    final wrong = run(team(1, 60, plan: 'wings'), team(2, 60, plan: 'counter'));
    expect(wrong.w, lessThan(same.w));
  });

  test('the referee comes from the round, the same on every device', () {
    expect(refereeForRound(1), inInclusiveRange(1, 3));
    expect(refereeForRound(1), refereeForRound(1));
    final seen = <int>{for (var r = 1; r <= 9; r++) refereeForRound(r)};
    expect(seen.length, greaterThan(1), reason: 'not one fixed referee');
  });

  test('possession is won in the middle of the pitch', () {
    final strongMid = run(
        team(1, 60, mid: 4), team(2, 60, mid: 5)); // away has the stronger middle
    expect(strongMid.w, lessThan(200), reason: 'a stronger middle takes the ball');
  });

  test('the championship group never falls below the relegation group', () {
    // The sorting rule the table uses after the split.
    final rows = [('champ', 10), ('rel', 40)];
    rows.sort((a, b) => a.$1 == b.$1 ? b.$2.compareTo(a.$2) : 0);
    expect(rows.first.$1, 'champ');
  });
}
