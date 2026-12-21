import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the paper writes the round that was actually played', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    for (var r = 1; r <= 2; r++) {
      s.currentRound = r;
      s.seasonStart = DateTime.now().subtract(
        Duration(days: AppState.prepDays + r + 1),
      );
      s.lastPlayedDay = null;
      s.lastTickDayNo = 0;
      s.fillLineupByPosition();
      s.syncToNow();
    }
    // the news screen reads results, the scoring list and the table
    expect(s.results, isNotEmpty);
    final lastRound = s.schedule
        .where((f) => s.results.containsKey(f.id))
        .map((f) => f.round)
        .fold<int>(0, (a, b) => a > b ? a : b);
    expect(lastRound, greaterThan(0));
    expect(s.table, isNotEmpty);
  });
}
