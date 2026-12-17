import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the league splits into 7 and 14 after 21 rounds', () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(s.schedule.where((f) => f.round <= 21).length, 210,
        reason: '21 clubs play a single round of 21 rounds, 10 matches each');
    expect(s.splitDone, isFalse);

    for (var r = 1; r <= 21; r++) {
      s.currentRound = r;
      s.seasonStart =
          DateTime.now().subtract(Duration(days: AppState.prepDays + r));
      s.lastPlayedDay = null;
      s.fillLineupByPosition();
      s.syncToNow();
    }

    expect(s.splitDone, isTrue);
    expect(s.champGroup.length, 7);
    expect(s.relGroup.length, 14);

    // both groups play rounds 22-28, then the relegation group alone to 34
    for (var r = 22; r <= 28; r++) {
      expect(s.schedule.where((f) => f.round == r).length, 10);
    }
    for (var r = 29; r <= 34; r++) {
      expect(s.schedule.where((f) => f.round == r).length, 7);
    }
    expect(s.maxRoundNo, 34);
    expect(
        s.schedule
            .where((f) => f.round > 21 && s.champGroup.contains(f.homeId))
            .length,
        21);
    expect(
        s.schedule
            .where((f) => f.round > 21 && s.relGroup.contains(f.homeId))
            .length,
        91);

    // the table is the two groups, points carried from the first phase
    expect(s.table.length, 21);
    final champ = s.table.take(7).toList();
    expect(champ.every((r) => s.champGroup.contains(r.clubId)), isTrue);
    expect(champ.first.played, 20,
        reason: 'all twenty first-phase matches count, not only the six inside the group');

    // one group round later every championship club has played 21
    s.currentRound = 22;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 25));
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
    s.syncToNow();
    final after = s.table.take(7).toList();
    expect(after.where((r) => r.played == 21).length, 6,
        reason: 'seven clubs, three matches a round: one club rests');
    expect(s.table.skip(7).every((r) => s.relGroup.contains(r.clubId)), isTrue);
  });

  test('the season is 47 days: league, then the cup, then the super cup',
      () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(AppState.seasonDays, 47);
    expect(s.dayOfRound(1), 4);
    expect(s.dayOfRound(21), 24);
    expect(s.dayOfRound(34), 37);
    expect(AppState.cupDays.first, 38);
    expect(AppState.cupFinalDay, 46);
    expect(AppState.superCupDay, 47);
    final days = s.calendarDays;
    expect(days.length, 47);
    expect(days.last.$1, 47);
    expect(days[37].$2, contains('كأس'));
    expect(days[46].$2, contains('السوبر'));
    // no league round shares a day with a cup day
    for (final d in AppState.cupDays) {
      final label = days[d - 1].$2;
      expect(label.contains('الجولة'), isFalse);
    }
  });
}
