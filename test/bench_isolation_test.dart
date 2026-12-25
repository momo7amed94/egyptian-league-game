import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bench is seven and never holds a starter, in every club', () async {
    final s = AppState.I;
    await s.loadDemo();
    for (final c in s.clubs) {
      s.club = c;
      s.lineup.clear();
      s.fillLineupByPosition();
      final xi = s.startingXI.map((p) => p.id).toSet();
      expect(xi.length, 11, reason: '${c.ar}: a full eleven');
      final bench = s.benchPlayersFor(c);
      expect(bench.length, 7, reason: '${c.ar}: a bench of seven');
      final overlap =
          bench.where((p) => xi.contains(p.id)).map((p) => p.ar).toList();
      expect(overlap, isEmpty,
          reason: '${c.ar}: a starter cannot sit on the bench as well');
      expect(bench.map((p) => p.id).toSet().length, 7,
          reason: '${c.ar}: no player twice on the bench');
      expect(bench.where((p) => p.grp == 'GK').length, 1,
          reason: '${c.ar}: exactly one keeper on the bench');
    }
  });
}
