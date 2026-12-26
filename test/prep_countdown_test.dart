import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/fmt.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/season_cloud.dart';

/// محمد (٢٦ ديسمبر ٢٠٢٦): الموسم بيبدأ بتلات أيام إعداد، والعدّ بيتصفّر.
/// الشاشة لازم تقول كام يوم فاضل، مش تعرض «الجولة ١» طول الإعداد.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the countdown says the days in the right Arabic', () {
    expect(prepCountdown(3, true), 'فاضل 3 أيام إعداد');
    expect(prepCountdown(2, true), 'فاضل يومين');
    expect(prepCountdown(1, true), 'فاضل يوم');
    expect(prepCountdown(0, true), isNull);
    expect(prepCountdown(3, false), '3 days of preparation left');
    expect(prepCountdown(1, false), 'One day of preparation left');
    expect(prepCountdown(0, false), isNull);
  });

  test('a fresh season counts three days down to round one', () async {
    freezeClock(DateTime(2026, 12, 26, 12, 0));
    final s = AppState.I;
    await s.loadDemo();
    s.club = null;
    await s.pickClub(s.clubs.first);
    s.seasonStart = appNow();
    expect(s.prepDaysLeft, 3, reason: 'day one: three days of preparation');
    s.seasonStart = appNow().subtract(const Duration(days: 1));
    expect(s.prepDaysLeft, 2);
    s.seasonStart = appNow().subtract(const Duration(days: 2));
    expect(s.prepDaysLeft, 1);
    s.seasonStart = appNow().subtract(const Duration(days: 3));
    expect(s.prepDaysLeft, 0, reason: 'kick-off day: nothing left to count');
  });

  test('the calendar gives round one only after the preparation days', () {
    final start = DateTime(2026, 12, 25, 20, 15);
    int at(DateTime now) {
      freezeClock(now);
      return SeasonCloud.I.roundFor(start,
          prepDays: AppState.prepDays, maxRound: AppState.leagueRounds);
    }

    expect(at(DateTime(2026, 12, 25, 21, 0)), 1);
    expect(at(DateTime(2026, 12, 26, 22, 0)), 1);
    expect(at(DateTime(2026, 12, 27, 22, 0)), 1);
    expect(at(DateTime(2026, 12, 28, 22, 0)), 1);
    expect(at(DateTime(2026, 12, 29, 22, 0)), 2);
  });
}
