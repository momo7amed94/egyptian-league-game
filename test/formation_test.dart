import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('changing formation re-assigns every slot and keeps the shape valid', () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(s.formationCode, '4-2-3-1');
    final oldSpots = s.slots.map((x) => '${x.x},${x.y}').toList();
    expect(s.lineup.length, greaterThanOrEqualTo(11));

    s.setFormation('4-4-2');
    expect(s.formationCode, '4-4-2');
    final newSpots = s.slots.map((x) => '${x.x},${x.y}').toList();
    expect(newSpots, isNot(equals(oldSpots)), reason: 'shape did not change');

    // every slot has a player, no player twice, and the player fits the slot group
    expect(s.lineup.length, 11);
    expect(s.lineup.values.toSet().length, 11);
    final club = s.club!;
    for (final slot in s.slots) {
      final id = s.lineup[slot.key];
      expect(id, isNotNull, reason: 'slot ${slot.key} empty');
      final p = club.players.firstWhere((p) => p.id == id);
      expect(p.grp, slot.group, reason: 'slot ${slot.key} got a ${p.grp}');
    }

    // back and forth keeps working
    s.setFormation('4-3-3');
    expect(s.formationCode, '4-3-3');
    expect(s.slots.length, 11);
    expect(s.lineup.length, 11);
    expect(s.lineup.values.toSet().length, 11);
  });
}
