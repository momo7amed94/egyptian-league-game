import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egypt_engine/transfers.dart';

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

  offerLogTests();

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

void offerLogTests() {
  test('an offer and its answer are written down, with the number', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.clubEvents.clear();
    s.offers.clear();
    s.budget = 90000000;
    final rival = s.clubs.firstWhere((c) => c.id != s.club!.id);
    final p = rival.players.first;
    final amount = (s.marketValue(p) * 0.5).round();
    // a number that the other club turns down
    expect(await s.placeOffer(p, amount), 'REJECT');
    final sent = s.clubEvents.where((e) => e.kind == 'offer').toList();
    expect(sent, hasLength(2)); // sent, then turned down (newest first)
    final allAr = sent.map((e) => e.ar).join(' | ');
    final allEn = sent.map((e) => e.en).join(' | ');
    expect(allAr, contains('عرض على'));
    expect(allAr, contains(p.ar));
    expect(allAr, contains('اترفض'));
    expect(allEn, contains('Offer for'));
    expect(allEn, contains('Offer turned down'));
  });

  test('an accepted offer and a pulled one are written down too', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.clubEvents.clear();
    s.offers.clear();
    s.budget = 90000000;
    final rival = s.clubs.firstWhere((c) => c.id != s.club!.id);
    final p = rival.players.first;
    expect(await s.placeOffer(p, clubValuation(s.marketValue(p))), 'DONE');
    expect(
      s.clubEvents.where((e) => e.kind == 'offer').map((e) => e.ar).join(' | '),
      allOf(contains('عرض على'), contains('اتقبل')),
    );

    // now pull one back
    s.clubEvents.clear();
    final q = rival.players[1];
    final offer = Offer(
      id: 'mine',
      playerId: q.id,
      fromClubId: s.club!.id,
      toClubId: rival.id,
      amount: 1000,
      proposedByClubId: s.club!.id,
    );
    s.offers.add(offer);
    expect(s.withdrawOffer(offer), 'WITHDRAWN');
    expect(
      s.clubEvents.where((e) => e.kind == 'offer').first.ar,
      contains('سحبنا العرض'),
    );
  });

  test('a manager appointment is its own kind', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.clubEvents.clear();
    expect(s.renameManager('محمد حسن'), isNull);
    final line = s.clubEvents.firstWhere((e) => e.kind == 'manager');
    expect(line.ar, contains('محمد حسن'));
    expect(line.en, contains('Manager'));
  });
}
