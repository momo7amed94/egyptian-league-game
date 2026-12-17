import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('season opens with three preparation days and never catches up', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;

    // day 1 of the season: round 1 is three days away, nothing is due
    s.seasonStart = DateTime.now();
    expect(s.inPrep, isTrue);
    expect(s.prepDaysLeft, AppState.prepDays);
    final k1 = s.kickoffFor(1);
    expect(k1.difference(DateTime(s.seasonStart!.year, s.seasonStart!.month, s.seasonStart!.day)).inDays,
        AppState.prepDays);
    expect(k1.hour, AppState.kickoffHour);
    expect(s.syncToNow(), 0, reason: 'nothing may be simulated during preparation');
    expect(s.results, isEmpty);
    expect(s.currentRound, 1);

    // the app was closed for nine days: only the due round plays, no burst
    s.seasonStart = DateTime.now().subtract(const Duration(days: AppState.prepDays + 9));
    s.lastPlayedDay = null;
    expect(s.syncToNow(), 1);
    expect(s.currentRound, 2);
    final fixturesPerRound = s.schedule.where((f) => f.round == 1).length;
    expect(s.results.length, fixturesPerRound);
    // opening again on the same day plays nothing more
    expect(s.syncToNow(), 0);
    expect(s.currentRound, 2);
  });

  test('a finished season can roll over into a new one', () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(s.seasonOver, isFalse);
    // play the first phase so the league splits, then the last round
    s.currentRound = 21;
    s.seasonStart = DateTime.now().subtract(Duration(days: s.dayOfRound(21)));
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
      s.syncToNow();
    expect(s.splitDone, isTrue);
    // play every one of my own remaining fixtures
    for (var i = 0; i < 60; i++) {
      final mine = s.schedule
          .where((f) => (f.homeId == s.club!.id || f.awayId == s.club!.id) &&
              !s.results.containsKey(f.id))
          .toList();
      if (mine.isEmpty) break;
      s.currentRound = mine.first.round;
      s.seasonStart = DateTime.now()
          .subtract(Duration(days: s.dayOfRound(s.currentRound)));
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }
    expect(s.seasonOver, isTrue);
    final oldFixtures = 210; // the single round: 21 rounds of 10 matches
    s.startNewSeason();
    expect(s.currentRound, 1);
    expect(s.results, isEmpty);
    expect(s.schedule.length, oldFixtures);
    expect(s.seasonIncome, 0);
    expect(s.seasonSponsor, 0);
    expect(s.inPrep, isTrue);
  });
}
