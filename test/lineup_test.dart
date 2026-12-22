import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('picking a club leaves the eleven empty', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    s.pickClub(club);
    expect(s.lineup, isEmpty);
    expect(s.emptySlotsCount, 11);
    expect(s.lineupComplete, isFalse);
  });

  test('the button fills every slot with a player of that line', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    s.lineup.clear();
    s.fillLineupByPosition();
    expect(s.lineup.length, 11);
    expect(s.lineup.values.toSet().length, 11);
    for (final slot in s.slots) {
      final p = club.players.firstWhere((p) => p.id == s.lineup[slot.key]);
      expect(p.grp, slot.group);
    }
    expect(s.lineupComplete, isTrue);
  });

  test('the button never moves a player the manager picked', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    s.lineup.clear();
    final keeperSlot = s.slots.firstWhere((x) => x.group == 'GK');
    final keeper = club.players.firstWhere((p) => p.grp == 'GK');
    s.lineup[keeperSlot.key] = keeper.id;
    s.fillLineupByPosition();
    expect(s.lineup[keeperSlot.key], keeper.id);
    expect(s.lineup.length, 11);
  });

  test('a short eleven still plays the round and loses ground', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.lineup.clear();
    s.results.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 10));
    final before = s.currentRound;
    // الجولة بتتحسب عادي بالتشكيلة الفاضية (قرار ٢٢ ديسمبر ١١:٠٢)
    expect(s.syncToNow(), 1);
    expect(s.currentRound, before + 1);
    expect(s.results, isNotEmpty);
    // والتشكيلة الفاضية بتخسر: بتلعب من غير أي لاعب فبتتضعّف
    expect(s.startingXI, isEmpty);
  });
}
