import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Owner's decision, 18 Dec 2026, 8:14 PM: "No promotion and no relegation."
  // The same clubs must start the next season; only the calendar and the
  // results reset.
  test('the next season keeps every club: no promotion, no relegation', () async {
    final s = AppState.I;
    await s.loadDemo();
    final before = s.league!.clubs.map((c) => c.id).toList()..sort();
    final rounds = s.schedule.length;
    s.startNewSeason();
    final after = s.league!.clubs.map((c) => c.id).toList()..sort();
    expect(after, before);
    expect(s.results, isEmpty);
    expect(s.currentRound, 1);
    expect(s.schedule.length, rounds);
  });

  test('a rolled season keeps the manager at his own club', () async {
    final s = AppState.I;
    await s.loadDemo();
    final mine = s.club!.id;
    s.startNewSeason();
    expect(s.club?.id, mine);
  });
}
