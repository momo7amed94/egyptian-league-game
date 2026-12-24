import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the season starts the day the manager picks his club', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.club = null;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 12));
    s.currentRound = 6;
    final club = s.clubs.first;
    await s.pickClub(club);

    expect(s.club!.id, club.id);
    // His own day one, not the older shared calendar he never played.
    expect(s.seasonDay, 1);
    expect(s.currentRound, 1);
  });

  test('three days of preparation before the opening round', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.club = null;
    await s.pickClub(s.clubs.first);

    expect(AppState.prepDays, 3);
    final first = s.kickoffFor(1);
    final day1 = DateTime(s.seasonStart!.year, s.seasonStart!.month,
        s.seasonStart!.day, AppState.kickoffHour);
    expect(first.difference(day1).inDays, AppState.prepDays);
    expect(s.matchDue, isFalse);
    expect(s.inPrep, isTrue);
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
