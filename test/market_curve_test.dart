import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a club from abroad refuses a cheap offer outright', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 90000000;
    final p = s.clubs.firstWhere((c) => c.id != s.club!.id).players.first;
    final value = s.marketValue(p);
    final cheap = Listing(p.id, -2, (value * 0.6).round(), 3);
    expect(s.makeOffer(cheap), 'REJECT');
    expect(s.club!.players.any((x) => x.id == p.id), isFalse);
  });

  test('the market thins out after halfway', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.currentRound = 1;
    s.market.clear();
    s.refillMarketForTest();
    final early = s.market.length;
    s.currentRound = AppState.leagueRounds;
    s.market.clear();
    s.refillMarketForTest();
    expect(s.market.length, lessThan(early));
  });
}
