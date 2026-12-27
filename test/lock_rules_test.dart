import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/data/app_state.dart';

/// القفل مسموح في حالة واحدة بس: الجولة بدأت (الوقت عدّى) والماتش ما اتفرجش عليه.
/// فترة الإعداد مفيش فيها أي قفل — قرار محمد (٢٨ ديسمبر ٢٠٢٦).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> freshSeason() async {
    freezeClock(DateTime(2026, 12, 28, 12, 0));
    final s = AppState.I;
    await s.loadDemo();
    s.club = null;
    await s.pickClub(s.clubs.first);
    s.seasonStart = appNow();
    s.currentRound = 1;
    s.results.clear();
    s.lastPlayedDay = null;
    s.matchWatched = false;
    s.fillLineupByPosition();
    return s;
  }

  test('a manager who just signed is not locked during preparation', () async {
    final s = await freshSeason();
    expect(s.seasonDay, 1);
    expect(s.prepDaysLeft, AppState.prepDays);
    expect(s.matchDue, isFalse);
    expect(s.lineupLocked, isFalse);
    expect(s.settingsLocked, isFalse);
  });

  test('preparation stays open even on the last preparation day', () async {
    final s = await freshSeason();
    s.seasonStart = appNow().subtract(const Duration(days: 2));
    expect(s.seasonDay, 3);
    expect(s.matchDue, isFalse);
    expect(s.lineupLocked, isFalse);
  });

  test('a played day does not lock anything while the round is not due',
      () async {
    final s = await freshSeason();
    // A stale save from earlier play today must not lock the screen.
    s.lastPlayedDay = s.todayKey;
    s.matchWatched = false;
    expect(s.matchDue, isFalse);
    expect(s.lineupLocked, isFalse);
  });

  test('the round is locked once its kick-off has passed', () async {
    final s = await freshSeason();
    s.seasonStart = appNow().subtract(const Duration(days: 4));
    s.currentRound = 1;
    expect(s.matchDue, isTrue, reason: 'round one kicked off yesterday night');
    expect(s.lineupLocked, isTrue);
  });

  test('watching the match unlocks the round again', () async {
    final s = await freshSeason();
    s.seasonStart = appNow().subtract(const Duration(days: 4));
    s.currentRound = 1;
    expect(s.lineupLocked, isTrue);
    s.markMatchWatched();
    expect(s.lineupLocked, isFalse);
  });
}
