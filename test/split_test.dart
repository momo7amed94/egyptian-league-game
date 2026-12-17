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
    expect(firstPhaseRounds, 19);
    expect(s.schedule.where((f) => f.round == 1).length, 10);

    // play the first phase
    s.results.clear();
    s.currentRound = 1;
    for (var r = 1; r <= 19; r++) {
      s.currentRound = r;
      s.lastPlayedDay = null;
      s.seasonStart =
          DateTime.now().subtract(Duration(days: AppState.prepDays + r));
      s.syncToNow();
    }
    s.currentRound = 20;
    s.lastPlayedDay = null;
    s.syncToNow();

    expect(s.splitDone, isTrue);
    final maxRound = s.schedule.map((f) => f.round).reduce((a, b) => a > b ? a : b);
    expect(maxRound, 32);
    // every club is in exactly one group, so every round has fixtures
    final round20 = s.schedule.where((f) => f.round == 20).toList();
    expect(round20.length, greaterThan(0));
    // the championship group has 6 clubs: 3 matches per round
    final champ = s.table.take(6).map((r) => r.clubId).toSet();
    final champMatches = round20
        .where((f) => champ.contains(f.homeId) && champ.contains(f.awayId))
        .length;
    expect(champMatches, 3);
  });
}
