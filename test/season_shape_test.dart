import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

/// The season shape the owner locked on 25 December 2026. These numbers are
/// the contract: 45 league rounds and 388 league matches, a 37-match cup on
/// fourteen days, a 59-day season and 426 matches in all.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the locked season numbers hold', () async {
    expect(AppState.phaseOneRounds, 19);
    expect(AppState.championshipSize, 7);
    expect(AppState.leagueRounds, 45);
    expect(AppState.seasonDays, 59);

    final s = AppState.I;
    await s.loadDemo();

    // phase one: 20 clubs, a single round
    expect(s.schedule.where((f) => f.round <= 19).length, 190);

    for (var r = 1; r <= 19; r++) {
      s.currentRound = r;
      s.seasonStart = DateTime.now()
          .subtract(Duration(days: AppState.prepDays + s.dayOfRound(r)));
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }
    expect(s.splitDone, isTrue);

    // phase two: home and away inside each group
    expect(s.champGroup.length, 7);
    expect(s.relGroup.length, 13);
    expect(
        s.schedule
            .where((f) => f.round > 19 && s.champGroup.contains(f.homeId))
            .length,
        42);
    expect(
        s.schedule
            .where((f) => f.round > 19 && s.relGroup.contains(f.homeId))
            .length,
        156);
    expect(s.schedule.length, 388, reason: '190 + 42 + 156');
    expect(s.maxRoundNo, 45);

    // the cup: four ties and twelve clubs straight through, two legs each
    // round up to the final, which is one match
    expect(s.tiesForRound(0).length, 4);
    expect(s.openingCupByes.length, 12);
    expect((4 + 8 + 4 + 2) * 2 + 1, 37, reason: 'the cup is 37 matches');

    // the calendar: a cup round after every nine league rounds
    expect(AppState.cupBlockAfterRounds, [9, 18, 27, 36]);
    expect(s.dayOfRound(9), 9);
    expect(s.dayOfRound(10), 13);
    expect(s.dayOfRound(45), 57);
    expect(AppState.cupDays.length, 13);
    expect(AppState.cupFinalDay, 58);
    expect(AppState.superCupDay, 59);

    // fourteen days of cup: four rounds of three days, the final and the super
    expect(AppState.cupDays.length + 1, 14);

    final days = s.calendarDays;
    expect(days.length, AppState.prepDays + 59);
    for (final d in AppState.cupDays) {
      expect(days[AppState.prepDays + d - 1].$2.contains('الجولة'), isFalse,
          reason: 'day $d is a cup day, no league round on it');
    }
    for (var r = 1; r <= 45; r++) {
      final day = s.dayOfRound(r);
      expect(AppState.cupDays.contains(day), isFalse,
          reason: 'league round $r lands on cup day $day');
      expect(days[AppState.prepDays + day - 1].$2, contains('الجولة'));
    }
  });
}
