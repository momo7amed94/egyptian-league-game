import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a listing has three rounds on the market and then leaves', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    s.market
      ..clear()
      ..add(Listing('probe-player', 1, 1000000, 3));
    for (var i = 0; i < 3; i++) {
      s.seasonStart = DateTime.now().subtract(Duration(days: i + 2));
      s.lastTickDayNo = 1;
      s.lastPlayedDay = null;
      s.currentRound = i + 2;
      s.syncToNow();
    }
    expect(s.market.any((l) => l.playerId == 'probe-player'), isFalse,
        reason: 'three rounds on the market, then he goes back to his club');
  });

  test('the cup draw is random but the same on every device', () async {
    final s = AppState.I;
    await s.loadDemo();
    final start = DateTime(2026, 12, 20, 21);
    s.seasonStart = start;
    s.rebuildCupForTest();
    final first = s.cupTies.map((t) => '${t.homeId}-${t.awayId}').toList();
    s.rebuildCupForTest();
    final second = s.cupTies.map((t) => '${t.homeId}-${t.awayId}').toList();
    expect(second, first, reason: 'the same season must draw the same bracket');
    // and it is not simply strongest against weakest
    final byRating = [...s.clubs]..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final strongest = byRating.first.id;
    final weakest = byRating.last.id;
    final paired = s.cupTies.any((t) =>
        (t.homeId == strongest && t.awayId == weakest) ||
        (t.homeId == weakest && t.awayId == strongest));
    expect(paired, isFalse, reason: 'a random draw should not always pair the extremes');
  });
}
