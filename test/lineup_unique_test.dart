import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a player in two slots is listed once in the eleven', () async {
    final s = AppState.I;
    await s.loadDemo();
    // Put the same man in three slots, the way a bad saved lineup would.
    final keys = s.slots.map((x) => x.key).toList();
    final id = s.club!.players.first.id;
    s.lineup.clear();
    s.lineup[keys[0]] = id;
    s.lineup[keys[1]] = id;
    s.lineup[keys[2]] = id;

    final xi = s.startingXI;
    expect(xi.where((p) => p.id == id).length, 1,
        reason: 'one man, one shirt');

    s.dedupeLineup();
    expect(s.lineup.values.where((v) => v == id).length, 1);
  });

  test('moving a player to another slot takes him out of the first', () async {
    final s = AppState.I;
    await s.loadDemo();
    final keys = s.slots.map((x) => x.key).toList();
    final id = s.club!.players.first.id;
    s.lineup.clear();
    s.setSlot(keys[0], id);
    s.setSlot(keys[1], id);
    expect(s.lineup[keys[0]], isNull);
    expect(s.lineup[keys[1]], id);
    expect(s.startingXI.where((p) => p.id == id).length, 1);
  });
}
