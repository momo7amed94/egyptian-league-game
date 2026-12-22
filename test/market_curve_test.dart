import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the listed price is the price: buying outright never gets refused', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 90000000;
    final p = s.clubs.firstWhere((c) => c.id != s.club!.id).players.first;
    final value = s.marketValue(p);
    final before = s.budget;
    final listing = Listing(p.id, -2, (value * 0.6).round(), 3);
    expect(s.makeOffer(listing), 'DONE');
    expect(s.club!.players.any((x) => x.id == p.id), isTrue);
    expect(s.budget, before - listing.price);
  });

  test('an offer below the price is the only place a club can say no', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 90000000;
    final p = s.clubs.firstWhere((c) => c.id != s.club!.id).players.first;
    final value = s.marketValue(p);
    final before = s.budget;
    expect(await s.placeOffer(p, (value * 0.5).round()), 'REJECT');
    expect(s.club!.players.any((x) => x.id == p.id), isFalse);
    expect(s.budget, before);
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
