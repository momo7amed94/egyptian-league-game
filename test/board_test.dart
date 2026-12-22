import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/board.dart';

void main() {
  test('البورد بيقيّم من المركز والكأس والفلوس والنقط', () {
    final good = boardReport(
      rank: 3,
      points: 24,
      roundsPlayed: 12,
      cupRound: 2,
      budget: 100000,
    );
    expect(good.met, 4);
    expect(good.score, 100);
    expect(good.mood, BoardMood.delighted);

    final bad = boardReport(
      rank: 18,
      points: 4,
      roundsPlayed: 12,
      cupRound: 0,
      budget: -5000,
    );
    expect(bad.met, 0);
    expect(bad.score, 0);
    expect(bad.mood, BoardMood.angry);
  });

  test('أول ٥ جولات البورد بيطلب مركز أسهل', () {
    final early = boardReport(
        rank: 9, points: 0, roundsPlayed: 3, cupRound: 0, budget: 0);
    expect(early.objectives.first.done, isTrue);
  });
}
