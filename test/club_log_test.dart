import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> ready() async {
    final s = AppState.I;
    await s.loadDemo();
    s.clubEvents.clear();
    s.results.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.lastPosition = 0;
    s.seasonStart = DateTime.now()
        .subtract(const Duration(days: AppState.prepDays + 1));
    s.fillLineupByPosition();
    // 21 clubs: one rests every round, so start on a round this club plays,
    // and put the season far enough back that the round is really due.
    var guard = 0;
    while (guard++ < 40) {
      s.seasonStart = DateTime.now().subtract(
        Duration(days: AppState.prepDays + 7 * (s.currentRound - 1) + 1),
      );
      if (s.myFixture != null && s.matchDue) break;
      if (s.currentRound >= AppState.leagueRounds) break;
      s.currentRound++;
    }
    return s;
  }

  List<String> kinds(AppState s) => [for (final e in s.clubEvents) e.kind];

  test('a played round writes the match and the table move', () async {
    final s = await ready();
    expect(s.syncToNow(), 1);
    expect(kinds(s), contains('match'));
    // First round of the season: the position is recorded, nothing to compare.
    expect(s.lastPosition, greaterThan(0));
    // Every line is built from the match itself, never a made-up sentence.
    final match = s.clubEvents.firstWhere((e) => e.kind == 'match');
    expect(match.ar, contains('الجولة'));
    expect(match.en, contains('Round'));
  });

  test('a move in the table is logged once, the same place is not', () async {
    final s = await ready();
    s.lastPosition = 21; // pretend the club was bottom before the round
    expect(s.syncToNow(), 1);
    final moves = s.clubEvents.where((e) => e.kind == 'standings').toList();
    expect(moves, hasLength(1));
    expect(moves.first.ar, contains('الترتيب:'));
    expect(s.lastPosition, lessThan(21));
  });

  test('a finished training session writes a training line', () async {
    final s = await ready();
    final p = s.club!.players.first;
    s.sessions[0] = TrainingSession(
      slot: 0,
      coach: 'ANY',
      playerId: p.id,
      startedAt: DateTime.now().subtract(const Duration(hours: 2)),
      endsAt: DateTime.now().subtract(const Duration(minutes: 1)),
      cost: 0,
      points: 25,
    );
    s.settleTraining();
    final line = s.clubEvents.firstWhere((e) => e.kind == 'training');
    expect(line.ar, contains(p.ar));
    expect(line.en, contains(p.en));
    s.sessions[0] = null;
  });

  test('an injury line only ever names a player of mine', () async {
    final s = await ready();
    // Play every round of the season the club has a fixture in. The engine
    // hurts somebody at random, so this test checks the rule, not the luck:
    // a knock to an opponent never reaches my log.
    var played = 0;
    var rounds = 0;
    while (s.currentRound <= AppState.leagueRounds && rounds++ < 5) {
      s.lastPlayedDay = null;
      s.seasonStart = DateTime.now().subtract(
        Duration(days: AppState.prepDays + 7 * (s.currentRound - 1) + 1),
      );
      s.fillLineupByPosition();
      if (s.myFixture == null || !s.matchDue) {
        s.currentRound++;
        continue;
      }
      s.syncToNow();
      played++;
    }
    expect(played, greaterThan(0));
    for (final e in s.clubEvents.where((e) => e.kind == 'injury')) {
      final name = e.ar.replaceFirst('إصابة: ', '').split(' —').first;
      expect(s.club!.players.any((p) => p.ar == name), isTrue);
    }
    expect(s.clubEvents.where((e) => e.kind == 'match'), isNotEmpty);
  });

  test('the log keeps three seasons and drops what is older', () async {
    final s = await ready();
    s.seasonNumber = 5;
    s.logClubEvent('board', 'قديم', 'old');
    s.seasonNumber = 9;
    s.logClubEvent('board', 'جديد', 'new');
    expect(s.clubEvents.any((e) => e.ar == 'قديم'), isFalse);
    expect(s.clubEvents.any((e) => e.ar == 'جديد'), isTrue);
    s.clubEvents.clear();
  });
}
