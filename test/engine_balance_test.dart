import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';

List<PlayerPick> xi(int rating) => List.generate(
      11,
      (i) => PlayerPick('p$i', 'لاعب $i', 'P$i',
          i == 0 ? 'GK' : (i <= 4 ? 'DEF' : (i <= 8 ? 'MID' : 'FWD')), rating),
    );

({int w, int d, int l}) run({
  required int strong,
  required int weak,
  double weakStyle = 0,
}) {
  var w = 0, d = 0, l = 0;
  for (var round = 1; round <= 300; round++) {
    final res = simulateMatch(
      home: TeamSetup(
          clubId: 1,
          nameAr: 'قوي',
          nameEn: 'Strong',
          squadRating: strong.toDouble(),
          xiRating: strong.toDouble()),
      away: TeamSetup(
          clubId: 2,
          nameAr: 'ضعيف',
          nameEn: 'Weak',
          squadRating: weak.toDouble(),
          xiRating: weak.toDouble(),
          styleBonus: weakStyle),
      round: round,
      homeSquad: xi(strong),
      awaySquad: xi(weak),
    );
    if (res.homeGoals > res.awayGoals) {
      w++;
    } else if (res.homeGoals == res.awayGoals) {
      d++;
    } else {
      l++;
    }
  }
  return (w: w, d: d, l: l);
}

void main() {
  test('the engine behaves like OSM across the three key scenarios', () {
    final big = run(strong: 80, weak: 65);
    final bigTactics = run(strong: 80, weak: 65, weakStyle: 8);
    final close = run(strong: 80, weak: 77);

    // ignore: avoid_print
    print('15 pts apart, no tactics : ${big.w}W ${big.d}D ${big.l}L');
    // ignore: avoid_print
    print('15 pts apart, weak tactics: ${bigTactics.w}W ${bigTactics.d}D ${bigTactics.l}L');
    // ignore: avoid_print
    print('3 pts apart             : ${close.w}W ${close.d}D ${close.l}L');

    // a big gap is still a big gap: the favourite wins about three in four
    expect(big.w, inInclusiveRange(210, 245));
    // tactics decide the close ones, they do not overturn a big gap: the
    // favourite still wins more than half, and the underdog stays under a
    // quarter of the matches
    expect(bigTactics.w, greaterThanOrEqualTo(150));
    expect(bigTactics.l, lessThan(75));
    // a close match is close
    expect(close.w, inInclusiveRange(140, 180));
  });

  test('a red card changes the scoreline', () {
    int goalsFor({required int awayTackling, required int referee}) {
      var total = 0;
      for (var round = 1; round <= 200; round++) {
        final res = simulateMatch(
          home: const TeamSetup(
              clubId: 1,
              nameAr: 'قوي',
              nameEn: 'Strong',
              squadRating: 80,
              xiRating: 80),
          away: TeamSetup(
              clubId: 2,
              nameAr: 'ضعيف',
              nameEn: 'Weak',
              squadRating: 80,
              xiRating: 80,
              tackling: awayTackling),
          round: round,
          homeSquad: xi(80),
          awaySquad: xi(80),
          refereeStrictness: referee,
        );
        total += res.awayGoals;
      }
      return total;
    }

    final calm = goalsFor(awayTackling: 3, referee: 0);
    final strict = goalsFor(awayTackling: 3, referee: 4);
    // ignore: avoid_print
    print('away goals: lenient referee $calm, strict referee $strict');
    expect(strict, lessThan(calm));
  });
}
