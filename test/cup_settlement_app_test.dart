import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/match_ledger.dart';

class FakeCupLedger extends MemoryLedger {
  final Map<int, Map<String, dynamic>> receipts;
  FakeCupLedger(this.receipts);
  @override
  Future<Map<String, dynamic>?> readCupSettlement(String seasonId, int round) async =>
      receipts[round];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cup money and the trophy come from the server receipt, once', () async {
    final s = AppState.I;
    await s.loadDemo();
    final me = s.club!.id;
    final before = s.budget;
    s.ledger = FakeCupLedger({
      36: {
        'stage': 0,
        'award_by_club': {'$me': 250000},
        'next_pairs': [
          [1, 2], [3, 4], [5, 6], [7, 8],
        ],
      },
      38: {'stage': 1, 'award_by_club': {'$me': 0}},
      40: {'stage': 2, 'award_by_club': {'$me': 0}},
      42: {'stage': 3, 'award_by_club': {'$me': 0}},
      43: {
        'stage': 4,
        'champion_id': me,
        'award_by_club': {'$me': 5300000},
      },
    });
    s.firebaseReady = true;
    await s.applyServerCupSettlements();
    expect(s.budget, before + 250000 + 5300000);
    expect(s.cupChampionId, me);
    expect(s.cupSettled, {36, 38, 40, 42, 43});
    expect(s.tiesForRound(1), hasLength(4), reason: 'the receipt carries the next draw');
    await s.applyServerCupSettlements();
    expect(s.budget, before + 5550000, reason: 'a second read pays nothing again');
  });
}
