import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the game plays the due round by itself, one round a day', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.seasonStart = DateTime.now();
    s.fillLineupByPosition();

    // day one: preparation, nothing plays
    expect(s.syncToNow(), 0);
    expect(s.results, isEmpty);

    // day four: round one is due and plays without anyone pressing anything
    s.seasonStart = DateTime.now()
        .subtract(const Duration(days: AppState.prepDays + 1));
    s.lastPlayedDay = null;
    expect(s.syncToNow(), 1);
    expect(s.results, isNotEmpty);
    expect(s.currentRound, 2);
    expect(s.table.first.played, greaterThan(0));

    // six days missed: one round, no burst
    s.seasonStart = DateTime.now()
        .subtract(const Duration(days: AppState.prepDays + 6));
    s.lastPlayedDay = null;
    expect(s.syncToNow(), 1);
    expect(s.currentRound, 3);
  });
}
