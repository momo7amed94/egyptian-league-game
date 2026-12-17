import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the market lists players and selling waits for a buyer', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.ensureMarket();
    expect(s.market.length, AppState.marketSize);
    expect(s.market.every((l) => l.price > 0), isTrue);
    expect(s.market.every((l) => l.daysLeft > 0), isTrue);

    final p = s.club!.players.firstWhere((x) => (x.value ?? 0) > 500000);
    // a price under 75% of the value is refused
    expect(s.listForSale(p, ((p.value ?? 0) * 0.5).round()), 'PRICE');
    final ok = s.listForSale(p, ((p.value ?? 0) * 1.2).round());
    expect(ok, isNull);
    expect(s.myAsks.containsKey(p.id), isTrue);
    // listing is not a sale: the player is still in the squad
    expect(s.club!.players.any((x) => x.id == p.id), isTrue);

    // four is the cap
    var listed = s.myAsks.length;
    for (final x in s.club!.players) {
      if (listed >= AppState.maxAsks) break;
      if (s.myAsks.containsKey(x.id)) continue;
      if (s.listForSale(x, ((x.value ?? 0) * 1.1).round()) == null) listed++;
    }
    expect(s.myAsks.length, AppState.maxAsks);
    final extra = s.club!.players
        .firstWhere((x) => !s.myAsks.containsKey(x.id), orElse: () => p);
    if (!s.myAsks.containsKey(extra.id)) {
      expect(s.listForSale(extra, ((extra.value ?? 0) * 1.1).round()), 'LIMIT');
    }
  });
}
