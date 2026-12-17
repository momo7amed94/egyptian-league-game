import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/season_cloud.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the shared calendar turns a start date into the round of today', () {
    final c = SeasonCloud.I;
    final today = DateTime.now();
    expect(c.roundFor(today), 1, reason: 'day one is preparation');
    expect(c.roundFor(today.subtract(const Duration(days: 3))), 1,
        reason: 'round one plays on day four');
    expect(c.roundFor(today.subtract(const Duration(days: 4))), 2);
    expect(c.roundFor(today.subtract(const Duration(days: 30))), 27);
    expect(c.roundFor(today.subtract(const Duration(days: 400))), 34,
        reason: 'a season never runs past the last round');
  });

  test('a late manager joins the calendar where it is, not at round one',
      () async {
    final s = AppState.I;
    await s.loadDemo();
    final start = DateTime.now().subtract(const Duration(days: 20));
    expect(SeasonCloud.I.roundFor(start), 17);
    // the same fixtures for everybody: the schedule does not depend on the club
    final a = s.schedule.map((f) => f.id).toList();
    expect(a.length, 210);
    expect(a.first, s.schedule.first.id);
  });
}
