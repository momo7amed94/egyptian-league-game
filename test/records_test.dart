import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/records.dart';

void main() {
  const matches = [
    PlayedMatch(
      round: 1,
      homeId: 1,
      awayId: 2,
      homeGoals: 3,
      awayGoals: 0,
      notes: [
        MatchNote(type: 'goal', clubId: 1, playerId: 'a'),
        MatchNote(type: 'goal', clubId: 1, playerId: 'a'),
        MatchNote(type: 'goal', clubId: 1, playerId: 'b'),
        MatchNote(type: 'yellow', clubId: 2, playerId: 'z'),
      ],
    ),
    PlayedMatch(
      round: 2,
      homeId: 2,
      awayId: 1,
      homeGoals: 0,
      awayGoals: 1,
      notes: [
        MatchNote(type: 'goal', clubId: 1, playerId: 'a'),
        MatchNote(type: 'red', clubId: 2, playerId: 'z'),
      ],
    ),
    PlayedMatch(
      round: 3,
      homeId: 1,
      awayId: 3,
      homeGoals: 0,
      awayGoals: 4,
      notes: [
        MatchNote(type: 'goal', clubId: 3, playerId: 'c'),
        MatchNote(type: 'goal', clubId: 3, playerId: 'c'),
        MatchNote(type: 'goal', clubId: 3, playerId: 'c'),
        MatchNote(type: 'goal', clubId: 3, playerId: 'd'),
      ],
    ),
  ];

  test('the top scorers are counted from the goals, nobody else', () {
    final rows = topScorers(matches);
    expect(rows.first.goals, 3);
    final byName = {for (final r in rows) r.playerId: r};
    expect(byName['a']!.goals, 3);
    expect(byName['a']!.clubId, 1);
    expect(byName['c']!.goals, 3);
    expect(byName['c']!.clubId, 3);
    expect(byName['b']!.goals, 1);
    expect(rows.map((r) => r.playerId), containsAll(['a', 'b', 'c', 'd']));
    expect(rows.map((r) => r.playerId), isNot(contains('z')));
  });

  test('the limit caps the list and keeps the men on top', () {
    final rows = topScorers(matches, limit: 2);
    expect(rows, hasLength(2));
    expect(rows.first.goals, 3);
  });

  test('bookings are counted apart from goals', () {
    final rows = topBooked(matches);
    expect(rows, hasLength(1));
    expect(rows.first.playerId, 'z');
    expect(rows.first.yellow, 1);
    expect(rows.first.red, 1);
  });

  test('the marks are the best the matches actually produced', () {
    final marks = leagueMarksOf(matches);
    final biggest = marks.firstWhere((m) => m.kind == 'biggestWin');
    expect(biggest.clubId, 3);
    expect(biggest.value, 4); // 4-0 away
    expect(biggest.round, 3);

    final wildest = marks.firstWhere((m) => m.kind == 'highestScoring');
    expect(wildest.value, 4);

    final most = marks.firstWhere((m) => m.kind == 'mostGoals');
    expect(most.value, 4);

    final top = marks.firstWhere((m) => m.kind == 'topScorer');
    expect(top.value, 3);

    // club 1 kept two in a row (rounds 1 and 2), which is the season's best
    final sheets = marks.firstWhere((m) => m.kind == 'cleanSheets');
    expect(sheets.clubId, 1);
    expect(sheets.value, 2);
    expect(sheets.round, 2);
  });

  clubNumbersTests();

  test('a league with no matches has no marks', () {
    expect(leagueMarksOf(const []), isEmpty);
    expect(topScorers(const []), isEmpty);
    expect(topBooked(const []), isEmpty);
  });
}

void clubNumbersTests() {
  const matches = [
    PlayedMatch(
      round: 1,
      homeId: 1,
      awayId: 2,
      homeGoals: 2,
      awayGoals: 0,
      notes: [
        MatchNote(type: 'goal', clubId: 1, playerId: 'a'),
        MatchNote(type: 'goal', clubId: 1, playerId: 'a'),
        MatchNote(type: 'yellow', clubId: 2, playerId: 'z'),
      ],
    ),
    PlayedMatch(
      round: 2,
      homeId: 1,
      awayId: 3,
      homeGoals: 1,
      awayGoals: 0,
      notes: [MatchNote(type: 'goal', clubId: 1, playerId: 'b')],
    ),
    PlayedMatch(
      round: 3,
      homeId: 4,
      awayId: 1,
      homeGoals: 2,
      awayGoals: 0,
      notes: [MatchNote(type: 'red', clubId: 1, playerId: 'c')],
    ),
  ];

  test('club runs are the run each club is on right now', () {
    final rows = clubNumbers(
      matches,
      squadSize: const {1: 25},
      squadValue: const {1: 5000000},
    );
    final one = rows.firstWhere((r) => r.clubId == 1);
    expect(one.played, 3);
    expect(one.won, 2);
    expect(one.lost, 1);
    expect(one.points, 6);
    expect(one.goalsFor, 3);
    expect(one.goalsAgainst, 2);
    expect(one.yellow, 0);
    expect(one.red, 1);
    expect(one.consecutiveWins, 0); // the last match was a defeat
    expect(one.unbeaten, 0);
    expect(one.consecutiveLosses, 1);
    expect(one.squadSize, 25);
    expect(one.averagePlayerValue, 200000);
    // the club's own top scorer
    expect(one.topScorerId, 'a');
    expect(one.topScorerGoals, 2);

    final four = rows.firstWhere((r) => r.clubId == 4);
    expect(four.consecutiveWins, 1);
    expect(four.unbeaten, 1);
  });

  test('the league line counts every match once', () {
    final n = leagueNumbersOf(matches, transfers: 2, moneySpent: 3000000);
    expect(n.matches, 3);
    expect(n.goals, 5);
    expect(n.red, 1);
    expect(n.yellow, 1);
    expect(n.homeWins, 3); // every match in this list was won at home
    expect(n.awayWins, 0);
    expect(n.draws, 0);
    expect(n.averageTransferFee, 1500000);
    expect(n.goalsPerMatch, closeTo(5 / 3, 0.0001));
  });

  test('best forwards total goals and known assists only', () {
    final rows = bestForwardsOf(matches, assists: const {'b': 4});
    expect(rows.first.playerId, 'b');
    expect(rows.first.goals, 1);
    expect(rows.first.assists, 4);
    expect(rows.first.total, 5);
    expect(rows.first.assistsKnown, isTrue);
    final a = rows.firstWhere((r) => r.playerId == 'a');
    expect(a.assistsKnown, isFalse); // not on record, not a zero to trust
  });
}
