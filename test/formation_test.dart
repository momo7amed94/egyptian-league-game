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

    // nobody moves to another line and no player is picked twice; nobody new
    // is added, so a slot the old shape had no man for stays empty
    final club = s.club!;
    expect(s.lineup.values.toSet().length, s.lineup.length);
    for (final slot in s.slots) {
      final id = s.lineup[slot.key];
      if (id == null) continue;
      final p = club.players.firstWhere((p) => p.id == id);
      expect(p.grp, slot.group, reason: 'slot ${slot.key} got a ${p.grp}');
    }
    expect(s.lineup.length, lessThanOrEqualTo(11));

    // the button is what fills the rest
    s.fillLineupByPosition();
    expect(s.lineup.length, 11);
    for (final slot in s.slots) {
      final p = club.players.firstWhere((p) => p.id == s.lineup[slot.key]);
      expect(p.grp, slot.group);
    }

    // back and forth keeps working
    s.setFormation('4-3-3');
    expect(s.formationCode, '4-3-3');
    expect(s.slots.length, 11);
    expect(s.lineup.values.toSet().length, s.lineup.length);
  });
}
