import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/engine/engine.dart';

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
int reds(MatchResult r) => r.events.where((e) => e.type == 'red').length;

void main() {
  test('a strict referee books more than a lenient one', () {
    final lenient = simulateMatch(
      home: side(1, 1),
      away: side(2, 1),
      round: 5,
      homeSquad: squad(),
      awaySquad: squad(),
      refereeStrictness: 0,
    );
    final strict = simulateMatch(
      home: side(1, 1),
      away: side(2, 1),
      round: 5,
      homeSquad: squad(),
      awaySquad: squad(),
      refereeStrictness: 4,
    );
    expect(cards(strict), greaterThan(cards(lenient)));
  });

  test('reckless tackling under a strict referee can produce a red', () {
    final r = simulateMatch(
      home: side(1, 3),
      away: side(2, 3),
      round: 5,
      homeSquad: squad(),
      awaySquad: squad(),
      refereeStrictness: 4,
    );
    expect(reds(r), greaterThan(0));
  });

  test('same inputs give the same cards', () {
    final a = simulateMatch(
        home: side(1, 2), away: side(2, 2), round: 7,
        homeSquad: squad(), awaySquad: squad(), refereeStrictness: 2);
    final b = simulateMatch(
        home: side(1, 2), away: side(2, 2), round: 7,
        homeSquad: squad(), awaySquad: squad(), refereeStrictness: 2);
    expect(cards(a), cards(b));
  });
}
