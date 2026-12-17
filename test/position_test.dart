import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the penalty follows the documented steps', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    final cbSlot = s.slots.firstWhere((x) => x.labelEn == 'CB');
    final cmSlot = s.slots.firstWhere((x) => x.labelEn == 'DM');
    final stSlot = s.slots.firstWhere((x) => x.labelEn == 'ST');
    final gkSlot = s.slots.firstWhere((x) => x.group == 'GK');
    final rbSlot = s.slots.firstWhere((x) => x.labelEn == 'RB');

    final cb = club.players.firstWhere((p) => p.pos == 'Centre-Back');
    final cm = club.players.firstWhere((p) => p.pos == 'Central Midfield');
    final st = club.players.firstWhere((p) => p.pos == 'Centre-Forward');
    final gk = club.players.firstWhere((p) => p.pos == 'Goalkeeper');
    final lb = club.players.firstWhere((p) => p.pos == 'Left-Back');

    expect(s.slotPenalty(cbSlot, cb), 0, reason: 'his own role');
    expect(s.slotPenalty(cbSlot, lb), 1.5, reason: 'same line, other role');
    expect(s.slotPenalty(cmSlot, cb), 3.0, reason: 'next line');
    expect(s.slotPenalty(stSlot, cb), 5.0, reason: 'two lines away');
    expect(s.slotPenalty(gkSlot, st), 8.0, reason: 'striker in goal');
    expect(s.slotPenalty(cmSlot, gk), 8.0, reason: 'keeper outfield');
  });

  test('the eleven add up and the setup carries the total', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    final gkSlot = s.slots.firstWhere((x) => x.group == 'GK');
    final keeper = club.players.firstWhere((p) => p.grp == 'GK');
    final st = club.players.firstWhere((p) => p.grp == 'FWD');

    s.lineup[gkSlot.key] = keeper.id;
    final clean = s.lineupPenalty;
    s.lineup[gkSlot.key] = st.id;
    expect(s.lineupPenalty, clean + 8.0);
    final setup = s.setupFor(club, human: true);
    expect(setup.positionPenalty, clean + 8.0);
    expect(setup.attack, lessThan(setup.xiRating));
    expect(setup.defence, lessThan(setup.xiRating));
    expect(s.lineupWarnings.any((w) => w.contains(st.ar)), isTrue);
    expect(s.lineupWarnings.last, contains((clean + 8.0).toStringAsFixed(1)));
  });
}
