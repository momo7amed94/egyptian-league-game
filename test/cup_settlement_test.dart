import 'package:egypt_engine/cup_settlement.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/round.dart';
import 'package:flutter_test/flutter_test.dart';

ClubRoundInput side(int club) => ClubRoundInput(
  clubId: club,
  setup: TeamSetup(
    clubId: club,
    nameAr: '',
    nameEn: '',
    squadRating: 70,
    xiRating: 70,
  ),
  squad: [
    for (var i = 0; i < 11; i++)
      PlayerPick('$club-$i', '', '', i == 0 ? 'GK' : 'MID', 70),
  ],
);

MatchResult result(int home, int away, int hg, int ag) => MatchResult(
  homeId: home,
  awayId: away,
  homeGoals: hg,
  awayGoals: ag,
  homePossession: 50,
  homeShots: 0,
  awayShots: 0,
  homeOnTarget: 0,
  awayOnTarget: 0,
  events: const [],
  motmAr: '',
  motmEn: '',
);

void main() {
  test('two server legs aggregate by club, not by home column', () {
    final tie = settleCupTie(
      first: result(1, 2, 2, 0),
      second: result(2, 1, 1, 1),
      isFinal: false,
      homeAtDecider: side(2),
      awayAtDecider: side(1),
      seedRound: 701,
      winnerPrize: 250000,
    );
    expect((tie.homeAggregate, tie.awayAggregate), (3, 1));
    expect(tie.winnerId, 1);
    expect(tie.awardByClub, {1: 250000, 2: 0});
  });
  test(
    'neutral final sponsorship goes to both clubs, trophy prize only to winner',
    () {
      final tie = settleCupTie(
        first: result(1, 2, 0, 1),
        isFinal: true,
        homeAtDecider: side(1),
        awayAtDecider: side(2),
        seedRound: 704,
        winnerPrize: 5000000,
        sponsorPerClub: {1: 200000, 2: 400000},
      );
      expect(tie.winnerId, 2);
      expect(tie.awardByClub, {1: 100000, 2: 5200000});
    },
  );
  test(
    'level final has a deterministic winner and never pays twice within the calculation',
    () {
      CupSettlement run() => settleCupTie(
        first: result(1, 2, 2, 2),
        isFinal: true,
        homeAtDecider: side(1),
        awayAtDecider: side(2),
        seedRound: 704,
        winnerPrize: 5000000,
      );
      final a = run();
      final b = run();
      expect(a.extraTime, isNotNull);
      expect(a.winnerId, b.winnerId);
      expect(a.awardByClub, b.awardByClub);
      expect(a.awardByClub.values.reduce((a, b) => a + b), 5000000);
    },
  );
}
