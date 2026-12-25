import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the league splits into 7 and 13 after 19 rounds', () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(s.schedule.where((f) => f.round <= 19).length, 190,
        reason: '20 clubs play a single round of 19 rounds, 10 matches each');
    expect(s.splitDone, isFalse);

    for (var r = 1; r <= 19; r++) {
      s.currentRound = r;
      s.seasonStart =
          DateTime.now().subtract(Duration(days: AppState.prepDays + s.dayOfRound(r)));
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }

    expect(s.splitDone, isTrue);
    expect(s.champGroup.length, 7);
    expect(s.relGroup.length, 13);

    // rounds 20-33: both groups play, three and six matches
    for (var r = 20; r <= 33; r++) {
      expect(s.schedule.where((f) => f.round == r).length, 9);
    }
    // rounds 34-45: the relegation group alone
    for (var r = 34; r <= 45; r++) {
      expect(s.schedule.where((f) => f.round == r).length, 6);
    }
    expect(s.maxRoundNo, 45);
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

    // the table is the two groups, points carried from the first phase
    expect(s.table.length, 20);
    final champ = s.table.take(7).toList();
    expect(champ.every((r) => s.champGroup.contains(r.clubId)), isTrue);
    expect(champ.first.played, 19,
        reason: 'all nineteen first-phase matches count, not only the group ones');

    // one group round later every championship club has played 20
    s.currentRound = 20;
    s.seasonStart = DateTime.now()
        .subtract(Duration(days: AppState.prepDays + s.dayOfRound(20)));
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
    s.syncToNow();
    final after = s.table.take(7).toList();
    expect(after.where((r) => r.played == 20).length, 6,
        reason: 'seven clubs, three matches a round: one club rests');
    expect(s.table.skip(7).every((r) => s.relGroup.contains(r.clubId)), isTrue);
  });

  test('the season is 59 days: league, then the cup, then the super cup',
      () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(AppState.seasonDays, 59);
    expect(s.dayOfRound(1), 1);
    expect(s.dayOfRound(9), 9);
    expect(s.dayOfRound(10), 13);
    expect(s.dayOfRound(45), 57);
    expect(AppState.cupDays.first, 10);
    expect(AppState.cupFinalDay, 58);
    expect(AppState.superCupDay, 59);
    final days = s.calendarDays;
    expect(days.length, AppState.prepDays + 59);
    expect(days.last.$1, 59);
    expect(days[AppState.prepDays + 10 - 1].$2, contains('كأس'));
    expect(days[AppState.prepDays + 58 - 1].$2, contains('النهائي'));
    expect(days[AppState.prepDays + 59 - 1].$2, contains('السوبر'));
    // no league round shares a day with a cup day
    for (final d in AppState.cupDays) {
      final label = days[AppState.prepDays + d - 1].$2;
      expect(label.contains('الجولة'), isFalse);
    }
  });
}
