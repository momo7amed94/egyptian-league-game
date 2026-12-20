import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the game never sells a listed player to itself', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    final p = s.club!.players.firstWhere((x) => (x.value ?? 0) > 500000);
    final ask = ((p.value ?? 0) * 0.9).round();
    expect(s.listForSale(p, ask), isNull);
    final noteBefore = s.lastSaleNote;
    for (var i = 0; i < 60; i++) {
      s.seasonStart = DateTime.now().subtract(Duration(days: i + 2));
      s.lastTickDayNo = 0;
      s.lastPlayedDay = null;
      s.currentRound = 1 + i;
      s.syncToNow();
    }
    expect(
      s.myAsks.containsKey(p.id),
      isTrue,
      reason: 'only a real manager can buy him, never the daily tick',
    );
    expect(
      s.lastSaleNote,
      noteBefore,
      reason: 'no invented buyer, no invented sale',
    );
    expect(s.club!.players.any((x) => x.id == p.id), isTrue);
  });
}
