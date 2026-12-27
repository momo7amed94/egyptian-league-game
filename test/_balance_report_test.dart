import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';

List<PlayerPick> xi(int rating) => List.generate(
      11,
      (i) => PlayerPick('p$i', 'لاعب $i', 'P$i',
          i == 0 ? 'GK' : (i <= 4 ? 'DEF' : (i <= 8 ? 'MID' : 'FWD')), rating),
    );

double planBonus(String plan) {
  switch (plan) {
    case 'shoot':
      return 1.8;
    case 'counter':
      return 2.5;
    case 'wings':
      return 2.1;
    case 'longball':
      return 1.0;
    default:
      return 2.2;
  }
}

void main() {
  test('maxed vs neutral', () {
    var w = 0, d = 0, l = 0;
    for (var round = 1; round <= 500; round++) {
      final r = simulateMatch(
        home: TeamSetup(
            clubId: 1, nameAr: 'أ', nameEn: 'A', squadRating: 60, xiRating: 60,
            attRating: 60, midRating: 60, defRating: 60,
            styleBonus: 2.5 + 1.5, attackBonus: 5, defenceBonus: -4,
            press: 'high', tactic: 'attacking', plan: 'counter'),
        away: TeamSetup(
            clubId: 2, nameAr: 'ب', nameEn: 'B', squadRating: 60, xiRating: 60,
            attRating: 60, midRating: 60, defRating: 60,
            styleBonus: 2.2 + 1.5, plan: 'passing'),
        round: round, homeSquad: xi(60), awaySquad: xi(60), neutral: true);
      if (r.homeGoals > r.awayGoals) { w++; } else if (r.homeGoals == r.awayGoals) { d++; } else { l++; }
    }
    // ignore: avoid_print
    print('MAXED W=$w D=$d L=$l win%=${(w/5).toStringAsFixed(1)}');
  });

  test('plan spread', () {
    const plans = ['wings', 'passing', 'shoot', 'counter', 'longball'];
    final table = <String, List<int>>{};
    for (final me in plans) {
      var w = 0, d = 0, l = 0, gf = 0, ga = 0;
      for (final them in plans) {
        for (var round = 1; round <= 200; round++) {
          final r = simulateMatch(
            home: TeamSetup(
                clubId: 1,
                nameAr: 'أ',
                nameEn: 'A',
                squadRating: 60,
                xiRating: 60,
                attRating: 60,
                midRating: 60,
                defRating: 60,
                styleBonus: planBonus(me) + 1.5,
                plan: me),
            away: TeamSetup(
                clubId: 2,
                nameAr: 'ب',
                nameEn: 'B',
                squadRating: 60,
                xiRating: 60,
                attRating: 60,
                midRating: 60,
                defRating: 60,
                styleBonus: planBonus(them) + 1.5,
                plan: them),
            round: round + (me.hashCode % 1000) * 7,
            homeSquad: xi(60),
            awaySquad: xi(60),
            neutral: true,
          );
          gf += r.homeGoals;
          ga += r.awayGoals;
          if (r.homeGoals > r.awayGoals) {
            w++;
          } else if (r.homeGoals == r.awayGoals) {
            d++;
          } else {
            l++;
          }
        }
      }
      table[me] = [w, d, l, gf, ga];
      // ignore: avoid_print
      print('PLAN $me  W=$w D=$d L=$l  win%=${(w / 10).toStringAsFixed(1)} '
          'gf=${(gf / 1000).toStringAsFixed(2)} ga=${(ga / 1000).toStringAsFixed(2)}');
    }
  });
}
