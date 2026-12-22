import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/round.dart';

/// قرار محمد (٢٢ ديسمبر ٢٠٢٦): التطبيق عمره ما يملّي تشكيلة والسيرفر كمان.
/// النادي اللي مالوش تشكيلة محفوظة بينزل فاضي، والناقص بيضعّفه، والجولة
/// بتتحسب عادي: مفيش تأجيل ومفيش صناعة تشكيلة.
List<PlayerPick> eleven(int base) => [
      for (var i = 0; i < 11; i++)
        PlayerPick('p$i', 'لاعب $i', 'Player $i',
            i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')), base),
    ];

TeamSetup setup(int id, double rating) => TeamSetup(
      clubId: id,
      nameAr: 'نادي $id',
      nameEn: 'Club $id',
      squadRating: rating,
      xiRating: rating,
      human: true,
    );

void main() {
  test('نادي بتشكيلة فاضية بيلعب الجولة وبيتضعّف', () {
    final results = simulateRound(RoundInput(
      round: 1,
      fixtures: const [Fixture(1, 1, 2)],
      clubs: {
        1: ClubRoundInput(clubId: 1, setup: setup(1, 0), squad: const []),
        2: ClubRoundInput(clubId: 2, setup: setup(2, 60), squad: eleven(60)),
      },
    ));
    expect(results, hasLength(1));
    final r = results.single;
    // الفاضي بيخسر: مش بيتعادل ولا بيكسب على فريق كامل.
    expect(r.homeGoals, lessThanOrEqualTo(r.awayGoals));
  });

  test('تشكيلة ناقصة (٧ لاعبين) بتلعب عادي من غير ما توقف الجولة', () {
    final results = simulateRound(RoundInput(
      round: 1,
      fixtures: const [Fixture(1, 1, 2)],
      clubs: {
        1: ClubRoundInput(
            clubId: 1, setup: setup(1, 52), squad: eleven(52).take(7).toList()),
        2: ClubRoundInput(clubId: 2, setup: setup(2, 52), squad: eleven(52)),
      },
    ));
    expect(results, hasLength(1));
  });
}
