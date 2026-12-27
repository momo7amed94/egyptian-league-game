import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/match_ledger.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/round.dart';
import 'package:egypt_engine/round_json.dart';
import '../packages/engine/bin/pending_round.dart' as resolver;

MatchResult fakeResult(int home, int away) => MatchResult(
      homeId: home,
      awayId: away,
      homeGoals: 2,
      awayGoals: 1,
      homePossession: 55,
      homeShots: 12,
      awayShots: 8,
      homeOnTarget: 5,
      awayOnTarget: 3,
      events: const [],
      motmAr: '',
      motmEn: '',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the first write is the result and later writes are refused', () async {
    final ledger = MemoryLedger();
    final first = await ledger.claim(
        '2026-2027', '5_1_2', const MatchRecord(homeGoals: 2, awayGoals: 1));
    expect(first!.homeGoals, 2);
    final second = await ledger.claim(
        '2026-2027', '5_1_2', const MatchRecord(homeGoals: 0, awayGoals: 4));
    expect(second!.homeGoals, 2, reason: 'the stored result must stand');
    expect(second.awayGoals, 1);
  });

  test('a round with no result yet is reported as waiting', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.ledger = MemoryLedger();
    // a club with an odd league sits out one round: find the one he plays
    while (s.myFixture == null && s.currentRound < 20) {
      s.currentRound++;
    }
    s.results.clear();
    s.roundAwaitingFirstOpen = false;
    await s.refreshRoundResult();
    expect(s.roundAwaitingFirstOpen, isTrue);
    expect(s.results, isEmpty, reason: 'never invent a result to fill the wait');
  });

  test('the app never writes a result: the server one is adopted', () async {
    final s = AppState.I;
    await s.loadDemo();
    final ledger = MemoryLedger();
    s.ledger = ledger;
    while (s.myFixture == null && s.currentRound < 20) {
      s.currentRound++;
    }
    final f = s.myFixture!;
    // the server stored the result; the app reads it and adopts it
    await ledger.claim(AppState.seasonId, f.id,
        const MatchRecord(homeGoals: 2, awayGoals: 1));
    s.results[f.id] = fakeResult(f.homeId, f.awayId);
    await s.refreshRoundResult();
    expect(ledger.claims, 1, reason: 'only the server-side stand-in wrote');
    expect(s.results[f.id]!.homeGoals, 2);
    expect(s.results[f.id]!.awayGoals, 1);
    expect(s.roundAwaitingFirstOpen, isFalse);
  });

  test('the server result replaces whatever the device had', () async {
    final s = AppState.I;
    await s.loadDemo();
    final ledger = MemoryLedger();
    s.ledger = ledger;
    while (s.myFixture == null && s.currentRound < 20) {
      s.currentRound++;
    }
    final f = s.myFixture!;
    await ledger.claim(AppState.seasonId, f.id,
        const MatchRecord(homeGoals: 0, awayGoals: 3));
    s.results[f.id] = fakeResult(f.homeId, f.awayId);
    await s.refreshRoundResult();
    expect(s.results[f.id]!.homeGoals, 0);
    expect(s.results[f.id]!.awayGoals, 3);
  });

  test('the sheet is locked once kick-off has passed', () async {
    final s = AppState.I;
    await s.loadDemo();
    while (s.myFixture == null && s.currentRound < 20) {
      s.currentRound++;
    }
    s.lastPlayedDay = null;
    // before kick-off the manager can still change his eleven
    s.seasonStart = DateTime.now().add(const Duration(days: 1));
    expect(s.settingsLocked, isFalse);
    // once the round's kick-off is in the past, the sheet is in
    s.seasonStart = DateTime.now().subtract(
      Duration(days: AppState.prepDays + s.currentRound + 1),
    );
    expect(s.matchDue, isTrue);
    expect(s.settingsLocked, isTrue);
    expect(s.lineupLocked, isTrue);
    // the lock is the watch gate: it opens when the match has been watched,
    // not merely because the day's round has been played (قرار ٢٨ ديسمبر)
    s.lastPlayedDay = s.todayKey;
    s.matchWatched = false;
    expect(s.settingsLocked, isTrue);
    s.markMatchWatched();
    expect(s.settingsLocked, isFalse);
  });

  test('resolver uses both saved elevens and clients decode the same full report', () {
    final raw = File('packages/engine/test_vectors/round_6.json').readAsStringSync();
    final input = parseRoundInput(jsonDecode(raw) as Map<String, dynamic>);
    resolver.validateRound(input, 6);
    final f = input.fixtures.single;
    final result = simulateRound(input).single;
    final document = {
      'round': f.round,
      'home_id': f.homeId,
      'away_id': f.awayId,
      'home_goals': result.homeGoals,
      'away_goals': result.awayGoals,
      'report_json': jsonEncode(resolver.reportFor(result)),
    };
    final homeReader = decodeServerMatch(f, document);
    final awayReader = decodeServerMatch(f, Map.of(document));
    expect(resultFingerprint(homeReader), resultFingerprint(awayReader));
    expect(resultFingerprint(homeReader), resultFingerprint(result));
    expect(homeReader.ratings.keys, containsAll(input.clubs[f.homeId]!.squad.map((p) => p.id)));
    expect(awayReader.ratings.keys, containsAll(input.clubs[f.awayId]!.squad.map((p) => p.id)));
    expect(() => decodeServerMatch(Fixture(7, f.homeId, f.awayId), document), throwsFormatException);
  });

  test('an incomplete or repeated lineup cannot be settled by the resolver', () {
    final raw = File('packages/engine/test_vectors/round_6.json').readAsStringSync();
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final squad = data['clubs'][0]['squad'] as List;
    squad[1] = squad[0];
    expect(() => resolver.validateRound(parseRoundInput(data), 6), throwsStateError);
    squad.removeLast();
    expect(() => resolver.validateRound(parseRoundInput(data), 6), throwsStateError);
  });

  test('a complete server round advances the table once without local results', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.seasonStart = DateTime.now().subtract(
      const Duration(days: AppState.prepDays + 1),
    );
    final ledger = RoundFixtureLedger();
    s.ledger = ledger;
    await s.syncServerRound();
    expect(s.currentRound, 1);
    expect(s.results, isEmpty);
    expect(s.roundAwaitingFirstOpen, isTrue);
    ledger.complete = true;
    final fixtures = s.roundFixtures.toList();
    await s.syncServerRound();
    expect(s.currentRound, 2);
    expect(s.results.keys.toSet(), fixtures.map((f) => f.id).toSet());
    expect(s.results.values.every((result) => result.homeGoals == 2), isTrue);
    expect(s.roundAwaitingFirstOpen, isFalse);
    await s.syncServerRound();
    expect(s.currentRound, 2);
    expect(ledger.calls, 2);
  });
}

class RoundFixtureLedger extends MemoryLedger {
  bool complete = false;
  int calls = 0;

  @override
  Future<Map<String, MatchResult>?> readRound(
      String seasonId, int round, List<Fixture> fixtures) async {
    calls++;
    if (!complete) return {};
    return {for (final f in fixtures) f.id: fakeResult(f.homeId, f.awayId)};
  }
}
