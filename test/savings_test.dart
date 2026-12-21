import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/economy.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('money in the savings account earns two percent a match', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 20000000;
    expect(s.depositSavings(10000000), isNull);
    expect(s.savings, 10000000);
    expect(s.budget, 10000000);

    s.applySavingsInterest();
    expect(s.savings, greaterThan(10000000));
    expect(s.savingsEarned, (10000000 * Economy.savingsRate).round());
  });

  test(
    'withdrawing puts the money back, and a short account is refused',
    () async {
      final s = AppState.I;
      await s.loadDemo();
      s.budget = 5000000;
      expect(s.depositSavings(9000000), 'MONEY');
      expect(s.depositSavings(0), 'ZERO');
      expect(s.depositSavings(4000000), isNull);
      expect(s.withdrawSavings(4000000), isNull);
      expect(s.savings, 0);
      expect(s.budget, 5000000);
      expect(s.withdrawSavings(1), 'SHORT');
    },
  );
}
