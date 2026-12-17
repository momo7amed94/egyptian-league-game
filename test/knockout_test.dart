import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/engine/engine.dart';

TeamSetup setup(int id, double rating, {bool human = false}) => TeamSetup(
      clubId: id,
      nameAr: 'فريق $id',
      nameEn: 'Club $id',
      squadRating: rating,
      xiRating: rating,
      human: human,
    );

List<PlayerPick> squad(double rating, {int keeper = 60}) => [
      PlayerPick('gk', 'حارس', 'GK', 'GK', keeper),
      for (var i = 0; i < 10; i++)
        PlayerPick('p$i', 'لاعب $i', 'P$i', i < 4 ? 'DEF' : (i < 8 ? 'MID' : 'FWD'), rating.round()),
    ];

void main() {
  test('a shootout never ends level', () {
    for (var seed = 1; seed < 400; seed++) {
      final so = penaltyShootout(
        homeSquad: squad(70),
        awaySquad: squad(70),
        homeMorale: 0.7,
        awayMorale: 0.7,
        seed: seed,
      );
      expect(so.homeScore == so.awayScore, isFalse, reason: 'seed $seed tied');
      expect(so.homeScore, greaterThanOrEqualTo(0));
      expect(so.awayScore, greaterThanOrEqualTo(0));
    }
  });

  test('the better takers win more shootouts', () {
    var strong = 0;
    for (var seed = 1; seed < 600; seed++) {
      final so = penaltyShootout(
        homeSquad: squad(82, keeper: 78),
        awaySquad: squad(62, keeper: 48),
        homeMorale: 0.85,
        awayMorale: 0.55,
        seed: seed,
      );
      if (so.homeScore > so.awayScore) strong++;
    }
    expect(strong / 599, greaterThan(0.6));
  });

  test('extra time scores stay small and never negative', () {
    for (var round = 1; round < 200; round++) {
      final et = playExtraTime(
        home: setup(1, 65),
        away: setup(2, 55),
        round: round,
        homeFatigue: 0.5,
        awayFatigue: 0.5,
      );
      expect(et.homeGoals, inInclusiveRange(0, 4));
      expect(et.awayGoals, inInclusiveRange(0, 4));
      expect(et.events.every((e) => e.minute >= 91 && e.minute <= 120), isTrue);
    }
  });

  test('a tired side concedes more in extra time', () {
    var freshConceded = 0;
    var tiredConceded = 0;
    for (var round = 1; round < 800; round++) {
      freshConceded += playExtraTime(
        home: setup(1, 62),
        away: setup(2, 62),
        round: round,
        homeFatigue: 0.0,
        awayFatigue: 0.0,
      ).awayGoals;
      tiredConceded += playExtraTime(
        home: setup(1, 62),
        away: setup(2, 62),
        round: round,
        homeFatigue: 1.0,
        awayFatigue: 1.0,
      ).awayGoals;
    }
    expect(tiredConceded, greaterThan(freshConceded));
  });
}
