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
          DateTime.now().subtract(Duration(days: AppState.prepDays + r));
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }

    expect(s.splitDone, isTrue);
    expect(s.champGroup.length, 7);
    expect(s.relGroup.length, 13);

    // both groups play rounds 20-26, then the relegation group alone to 32
    for (var r = 20; r <= 26; r++) {
      expect(s.schedule.where((f) => f.round == r).length, 9);
    }
    for (var r = 27; r <= 32; r++) {
      expect(s.schedule.where((f) => f.round == r).length, 6);
    }
    expect(s.maxRoundNo, 32);
    expect(
        s.schedule
            .where((f) => f.round > 19 && s.champGroup.contains(f.homeId))
            .length,
        21);
    expect(
        s.schedule
            .where((f) => f.round > 19 && s.relGroup.contains(f.homeId))
            .length,
        78);

    // the table is the two groups, points carried from the first phase
    expect(s.table.length, 20);
    final champ = s.table.take(7).toList();
    expect(champ.every((r) => s.champGroup.contains(r.clubId)), isTrue);
    expect(champ.first.played, 19,
        reason: 'all nineteen first-phase matches count, not only the six inside the group');

    // one group round later every championship club has played 21
    s.currentRound = 20;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 23));
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
    s.syncToNow();
    final after = s.table.take(7).toList();
    expect(after.where((r) => r.played == 20).length, 6,
        reason: 'seven clubs, three matches a round: one club rests');
    expect(s.table.skip(7).every((r) => s.relGroup.contains(r.clubId)), isTrue);
  });

  test('the season is 42 days: league, then the cup, then the super cup',
      () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(AppState.seasonDays, 42);
    expect(s.dayOfRound(1), 1);
    expect(s.dayOfRound(19), 19);
    expect(s.dayOfRound(32), 32);
    expect(AppState.cupDays.first, 33);
    expect(AppState.cupFinalDay, 41);
    expect(AppState.superCupDay, 42);
    final days = s.calendarDays;
    expect(days.length, 42);
    expect(days.last.$1, 42);
    expect(days[32].$2, contains('كأس'));
    expect(days[41].$2, contains('السوبر'));
    // no league round shares a day with a cup day
    for (final d in AppState.cupDays) {
      final label = days[d - 1].$2;
      expect(label.contains('الجولة'), isFalse);
    }
  });
}
