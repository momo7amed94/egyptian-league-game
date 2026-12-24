import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/season_cloud.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a manager who joins late lands on the round the calendar is on',
      () async {
    // A season that started six days ago, with three preparation days: the
    // league is on round 4, and that is where a new manager enters.
    final start = DateTime.now().subtract(const Duration(days: 6));
    expect(
      SeasonCloud.I.roundFor(start,
          prepDays: AppState.prepDays, maxRound: AppState.leagueRounds),
      4,
    );
    // The day it starts there is no round yet: preparation.
    expect(
      SeasonCloud.I.roundFor(DateTime.now(),
          prepDays: AppState.prepDays, maxRound: AppState.leagueRounds),
      1,
    );
    // And it never runs past the last round of the season.
    expect(
      SeasonCloud.I.roundFor(
          DateTime.now().subtract(const Duration(days: 200)),
          prepDays: AppState.prepDays,
          maxRound: AppState.leagueRounds),
      AppState.leagueRounds,
    );
  });

  test('the opening round comes after the preparation days', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.club = null;
    await s.pickClub(s.clubs.first);

    expect(AppState.prepDays, 3);
    final day1 = DateTime(s.seasonStart!.year, s.seasonStart!.month,
        s.seasonStart!.day, AppState.kickoffHour);
    expect(s.kickoffFor(1).difference(day1).inDays, AppState.prepDays);
    // Round two is exactly one day after round one: one round a day.
    expect(s.kickoffFor(2).difference(s.kickoffFor(1)).inDays, 1);
  });

  test('a second round cannot land on the same day', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.club = null;
    await s.pickClub(s.clubs.first);

    final before = s.currentRound;
    s.lastPlayedDay = null;
    s.advanceRound();
    final once = s.currentRound;
    expect(once, greaterThan(before));

    // The same day has already been played: no further round today.
    s.lastPlayedDay = s.todayKey;
    s.advanceRound();
    expect(s.currentRound, once);
  });
}
