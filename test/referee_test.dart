import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';

TeamSetup side(int id, int tackling) => TeamSetup(
  clubId: id,
  nameAr: 'فريق $id',
  nameEn: 'Team $id',
  squadRating: 60,
  xiRating: 60,
  press: 'mid',
  tackling: tackling,
);

List<PlayerPick> squad() => const [
  PlayerPick('p1', 'لاعب أ', 'A', 'FWD', 70),
  PlayerPick('p2', 'لاعب ب', 'B', 'MID', 70),
  PlayerPick('p3', 'لاعب ج', 'C', 'DEF', 70),
  PlayerPick('p4', 'حارس', 'GK', 'GK', 70),
];

int cards(MatchResult r) => r.events.where((e) => e.type == 'card').length;
int redsOf(MatchResult r) => r.events.where((e) => e.type == 'red').length;

void main() {
  test('a strict referee books more than a lenient one', () {
    int total(int strictness, int tackling) {
      var n = 0;
      for (var round = 1; round <= 80; round++) {
        n += cards(
          simulateMatch(
            home: side(1, tackling),
            away: side(2, tackling),
            round: round,
            homeSquad: squad(),
            awaySquad: squad(),
            refereeStrictness: strictness,
          ),
        );
      }
      return n;
    }

    final lenient = total(0, 1);
    final middle = total(2, 1);
    final strict = total(4, 1);
    expect(middle, greaterThan(lenient));
    expect(strict, greaterThan(middle));
  });

  test('a red is possible at the strictest referee, likelier when both sides '
      'go in hard', () {
    int reds(int tackling) {
      var n = 0;
      for (var round = 1; round <= 120; round++) {
        n += redsOf(
          simulateMatch(
            home: side(1, tackling),
            away: side(2, tackling),
            round: round,
            homeSquad: squad(),
            awaySquad: squad(),
            refereeStrictness: 4,
          ),
        );
      }
      return n;
    }

    final gentle = reds(0);
    final hard = reds(3);
    expect(
      gentle,
      greaterThan(0),
      reason: 'a red can happen without recklessness',
    );
    expect(
      hard,
      greaterThan(gentle),
      reason: 'harder tackling brings more reds',
    );
  });

  test('same inputs give the same cards', () {
    final a = simulateMatch(
      home: side(1, 2),
      away: side(2, 2),
      round: 7,
      homeSquad: squad(),
      awaySquad: squad(),
      refereeStrictness: 2,
    );
    final b = simulateMatch(
      home: side(1, 2),
      away: side(2, 2),
      round: 7,
      homeSquad: squad(),
      awaySquad: squad(),
      refereeStrictness: 2,
    );
    expect(cards(a), cards(b));
  });
}
