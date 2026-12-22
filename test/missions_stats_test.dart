import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/missions.dart';

MatchResult _r(int round, int home, int away, int hg, int ag) => MatchResult(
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
  homeCorners: 0,
  awayCorners: 0,
  homeZones: const [33, 34, 33],
  awayZones: const [33, 34, 33],
  ratings: const {},
);

void main() {
  test('a season counted from the matches a club played', () {
    final results = [
      _r(1, 1, 2, 2, 0),
      _r(2, 3, 1, 1, 1),
      _r(3, 1, 4, 0, 3),
      _r(4, 5, 1, 0, 1),
    ];
    final s = seasonStats(clubId: 1, results: results, rank: 4, points: 7);
    expect(s.played, 4);
    expect(s.wins, 2);
    expect(s.draws, 1);
    expect(s.losses, 1);
    expect(s.goalsFor, 4);
    expect(s.goalsAgainst, 4);
    expect(s.cleanSheets, 2);
    expect(s.bestUnbeaten, 2);
    expect(s.rank, 4);
  });

  test('a club with no matches yet has empty numbers', () {
    final s = seasonStats(clubId: 9, results: const []);
    expect(s.played, 0);
    expect(s.wins, 0);
    expect(s.bestUnbeaten, 0);
  });
}
