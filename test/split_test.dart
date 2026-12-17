import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('after 19 rounds the league splits into two groups', () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(s.splitDone, isFalse);
    final firstPhaseRounds =
        s.schedule.map((f) => f.round).reduce((a, b) => a > b ? a : b);
    expect(firstPhaseRounds, 21);
    expect(s.schedule.where((f) => f.round == 1).length, 10);

    // play the first phase
    s.results.clear();
    s.currentRound = 1;
    for (var r = 1; r <= 21; r++) {
      s.currentRound = r;
      s.lastPlayedDay = null;
      s.seasonStart =
          DateTime.now().subtract(Duration(days: s.dayOfRound(r)));
      s.fillLineupByPosition();
      s.syncToNow();
    }
    s.currentRound = 22;
    s.seasonStart =
        DateTime.now().subtract(Duration(days: s.dayOfRound(22)));
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
      s.syncToNow();

    expect(s.splitDone, isTrue);
    final maxRound = s.schedule.map((f) => f.round).reduce((a, b) => a > b ? a : b);
    expect(maxRound, 47);
    // every club is in exactly one group, so every round has fixtures
    final round20 = s.schedule.where((f) => f.round == 22).toList();
    expect(round20.length, greaterThan(0));
    // 7 clubs in one group (3 matches, one resting) and 14 in the other (7)
    expect(round20.length, 10); // 7 clubs -> 3 matches with one resting
  });
}
