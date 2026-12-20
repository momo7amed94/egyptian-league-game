import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/match_ledger.dart';

class FakeMarketLedger extends MemoryLedger {
  final List<({String playerId, int clubId, int price})> listings;
  final Map<String, dynamic>? club;
  FakeMarketLedger(this.listings, this.club);
  @override
  Future<List<({String playerId, int clubId, int price})>?> readListings(
    String seasonId,
  ) async => listings;
  @override
  Future<Map<String, dynamic>?> readClub(String seasonId, int clubId) async =>
      club;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the market and the balance come from the server, not the phone',
    () async {
      final s = AppState.I;
      await s.loadDemo();
      final me = s.club!;
      final other = s.clubs.firstWhere((c) => c.id != me.id);
      final theirs = other.players.first;
      final mine = me.players.first;
      s.ledger = FakeMarketLedger(
        [(playerId: theirs.id, clubId: other.id, price: 750000)],
        {
          'budget': 12345678,
          'player_ids': [
            for (final p in me.players)
              if (p.id != mine.id) p.id,
            theirs.id,
          ],
        },
      );
      s.firebaseReady = true;
      await s.syncServerMarket();
      expect(s.budget, 12345678, reason: 'the server holds the balance');
      expect(s.market.map((l) => l.playerId), contains(theirs.id));
      expect(
        me.players.any((p) => p.id == theirs.id),
        isTrue,
        reason: 'a settled purchase puts him in my squad',
      );
      expect(
        me.players.any((p) => p.id == mine.id),
        isFalse,
        reason: 'a player the server says I no longer own leaves my squad',
      );
    },
  );
}
