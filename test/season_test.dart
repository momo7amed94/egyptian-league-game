import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the demo respects kickoff and never catches up', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;

    // Put the first kickoff in the future, regardless of the test runner clock.
    s.seasonStart = DateTime.now().add(const Duration(days: 1));
    expect(s.inPrep, isTrue);
    expect(AppState.prepDays, 3);
    final k1 = s.kickoffFor(1);
    expect(k1.difference(DateTime(s.seasonStart!.year, s.seasonStart!.month, s.seasonStart!.day)).inDays,
        AppState.prepDays);
    expect(k1.hour, AppState.kickoffHour);
    expect(s.syncToNow(), 0, reason: 'nothing may be simulated before kickoff');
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
    s.currentRound = 19;
    s.seasonStart = DateTime.now().subtract(
      Duration(days: AppState.prepDays + s.dayOfRound(19)),
    );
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
      s.seasonStart = DateTime.now().subtract(
        Duration(days: AppState.prepDays + s.dayOfRound(s.currentRound)),
      );
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }
    expect(s.seasonOver, isTrue);
    final oldFixtures = 190; // the single round: 19 rounds of 10 matches
    s.startNewSeason();
    expect(s.currentRound, 1);
    expect(s.results, isEmpty);
    expect(s.schedule.length, oldFixtures);
    expect(s.seasonIncome, 0);
    expect(s.seasonSponsor, 0);
    expect(s.nextKickoff.hour, AppState.kickoffHour);
    // Every season opens with the same three preparation days.
    // الفرق بيتقاس بأيام التقويم مش بالساعات: بعد ٢١:٠٠ الفرق بيبقى ٢ يوم
    // و٢٣ ساعة، و`inDays` بتقرّبه لـ٢ فالتيست كان بيفشل بعد ميعاد الجولة.
    final kickoffDay = DateTime(
        s.nextKickoff.year, s.nextKickoff.month, s.nextKickoff.day);
    final startDay = DateTime(s.seasonStart!.year, s.seasonStart!.month,
        s.seasonStart!.day);
    expect(
      kickoffDay.difference(startDay).inDays,
      AppState.prepDays,
      reason: 'every new season opens with the three preparation days',
    );
  });
}
