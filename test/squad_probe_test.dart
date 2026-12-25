import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('probe: does a simulated round shrink a squad?', () async {
    final s = AppState.I;
    await s.loadDemo();
    final ahly = s.clubs.firstWhere((c) => c.id == 7);
    s.club = ahly;
    final before = ahly.players.map((p) => p.id).toList();
    print('BEFORE ${before.length}');
    for (var i = 0; i < 4; i++) {
      s.advanceRound();
      print('after round ${i + 1}: ${ahly.players.length} ids=${ahly.players.length}');
    }
    final after = ahly.players.map((p) => p.id).toList();
    final lost = before.where((id) => !after.contains(id)).toList();
    print('LOST ${lost.length} $lost');
    print('allClubs=' + s.clubs.map((c) => '${c.id}:${c.players.length}').join(','));
  });
}
