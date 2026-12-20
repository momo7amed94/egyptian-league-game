import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/game_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a 1.2.0 save does not jump rounds when 1.3.0 opens it', () async {
    final s = AppState.I;
    await s.loadDemo();
    final oldStart = DateTime.now().subtract(const Duration(days: 5));
    final g = GameState(
      clubId: s.club!.id,
      round: 5,
      seasonStart: oldStart.toIso8601String(),
      lastTickDayNo: 4,
      schemaVersion: 1,
    );
    await s.restore(g);
    // the start date moved up three days, so the season day is the same as it
    // was under the old calendar
    expect(s.seasonStart!.difference(oldStart).inDays, 3);
    expect(s.seasonDay, 3, reason: 'five days minus the three that were prep');
    expect(s.currentRound, 5);
    // and no round fires on its own
    expect(s.syncToNow(), 0);
    expect(s.currentRound, 5);
  });
}
