import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the cup starts with league clubs and redrafts after every completed round',
    () async {
      final s = AppState.I;
      await s.loadDemo();
      final first = s.tiesForRound(0);
      expect(first, hasLength(5));
      final ids = {
        for (final t in first) ...[t.homeId, t.awayId],
      };
      expect(ids, hasLength(10));
      expect(s.openingCupByes, hasLength(11));
      expect(ids.intersection(s.openingCupByes.toSet()), isEmpty);
      expect({...ids, ...s.openingCupByes}, s.clubs.map((c) => c.id).toSet());
      expect(
        s.tiesForRound(1),
        isEmpty,
        reason: 'the next draw waits for the winners',
      );

      // play the whole season so every cup round is simulated
      for (var r = 1; r <= 21; r++) {
        s.currentRound = r;
        s.seasonStart = DateTime.now().subtract(
          Duration(days: AppState.prepDays + r + 1),
        );
        s.lastPlayedDay = null;
        s.fillLineupByPosition();
        s.syncToNow();
      }
      // The cup lives on separate days after the league.
      for (final day in [36, 38, 40, 42, AppState.cupFinalDay]) {
        s.seasonStart = DateTime.now().subtract(Duration(days: day - 1));
        s.lastPlayedDay = null;
        s.fillLineupByPosition();
        s.syncToNow();
      }
      expect(s.tiesForRound(1).length, 8);
    expect(s.tiesForRound(2).length, 4);
    expect(s.tiesForRound(3).length, 2);
    expect(s.tiesForRound(4).length, 1);
    expect(s.cupChampionId, isNotNull);
    expect(s.cupDone, isTrue);
    // every club that reached a round is in exactly one tie of it
    for (var r = 1; r < 5; r++) {
      final ids = <int>[];
      for (final t in s.tiesForRound(r)) {
        ids.addAll([t.homeId, t.awayId]);
      }
      expect(ids.toSet(), hasLength(ids.length), reason: 'round $r has a club twice');
    }
    expect(s.tiesForRound(4).single.winnerId, s.cupChampionId);
  });
}
