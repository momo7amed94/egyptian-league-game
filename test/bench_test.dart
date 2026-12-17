import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/engine/engine.dart';

TeamSetup setup(int id, double rating) => TeamSetup(
      clubId: id,
      nameAr: 'club$id',
      nameEn: 'club$id',
      squadRating: rating,
      xiRating: rating,
    );

List<PlayerPick> xi(int club) => [
      for (var i = 0; i < 11; i++)
        PlayerPick('${club}_$i', 'p$club$i', 'p$club$i',
            i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')), 65),
    ];

List<PlayerPick> bench(int club) => [
      for (var i = 11; i < 18; i++)
        PlayerPick('${club}_$i', 'b$club$i', 'b$club$i',
            i == 11 ? 'GK' : (i < 14 ? 'DEF' : (i < 16 ? 'MID' : 'FWD')), 60),
    ];

MatchResult play(int round, {bool withBench = true, int strictness = 2, int tackling = 1}) =>
    simulateMatch(
      home: TeamSetup(
          clubId: 10, nameAr: 'h', nameEn: 'h', squadRating: 66, xiRating: 66, tackling: tackling),
      away: TeamSetup(
          clubId: 20, nameAr: 'a', nameEn: 'a', squadRating: 62, xiRating: 62, tackling: tackling),
      round: round,
      homeSquad: xi(10),
      awaySquad: xi(20),
      homeBench: withBench ? bench(10) : const [],
      awayBench: withBench ? bench(20) : const [],
      refereeStrictness: strictness,
    );

void main() {
  test('an injury brings the nearest bench man on automatically', () {
    var injuries = 0;
    var subs = 0;
    for (var round = 1; round <= 200; round++) {
      final r = play(round);
      injuries += r.events.where((e) => e.type == 'injury').length;
      subs += r.events.where((e) => e.type == 'sub').length;
    }
    expect(injuries, greaterThan(0), reason: 'injuries happen during matches');
    expect(subs, greaterThan(0), reason: 'the bench covers the injuries');
    expect(subs, equals(injuries), reason: 'every injury with a bench is covered');
  });

  test('with an empty bench nobody comes on and the side is left short', () {
    var injuries = 0;
    for (var round = 1; round <= 200; round++) {
      final r = play(round, withBench: false);
      injuries += r.events.where((e) => e.type == 'injury').length;
      expect(r.events.where((e) => e.type == 'sub'), isEmpty);
    }
    expect(injuries, greaterThan(0));
  });

  test('a sending off still produces a full, valid result', () {
    var reds = 0;
    for (var round = 1; round <= 200; round++) {
      final r = play(round, strictness: 4, tackling: 3);
      reds += r.events.where((e) => e.type == 'red').length;
      expect(r.homeGoals, greaterThanOrEqualTo(0));
      expect(r.events.last.type, 'fulltime');
    }
    expect(reds, greaterThan(0), reason: 'a strict referee with hard tackling sends players off');
  });

  test('the tactics and the eleven are locked from kick off to full time', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 10));
    s.fillLineupByPosition();
    s.matchWatched = false;
    expect(s.lineupLocked, isFalse, reason: 'nothing played yet');
    expect(s.syncToNow(), 1);
    expect(s.lineupLocked, isTrue, reason: 'the match is being played');
    s.markMatchWatched();
    expect(s.lineupLocked, isFalse, reason: 'full time unlocks the screens');
  });
}
