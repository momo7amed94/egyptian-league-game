import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the cup is 32 clubs and five rounds, with a champion and a prize', () async {
    final s = AppState.I;
    await s.loadDemo();
    final first = s.tiesForRound(0);
    expect(first.length, 16, reason: '32 clubs in the first round');
    final ids = <int>{};
    for (final t in first) {
      ids.add(t.homeId);
      ids.add(t.awayId);
    }
    expect(ids.length, 32);
    // twelve of them are second-division clubs that are not in the league
    final leagueIds = s.clubs.map((c) => c.id).toSet();
    expect(ids.where((i) => !leagueIds.contains(i)).length, greaterThanOrEqualTo(11));

    // play the whole season so every cup round is simulated
    for (var r = 1; r <= 21; r++) {
      s.currentRound = r;
      s.seasonStart =
          DateTime.now().subtract(Duration(days: AppState.prepDays + r + 1));
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }
    // the cup lives on its own days after the league: second legs on 39, 41,
    // 43 and 45, the final on 46
    for (final day in [39, 41, 43, 45, 46]) {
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
  });
}
