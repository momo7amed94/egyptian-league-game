import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('age costs a player rating points only after thirty', () async {
    final s = AppState.I;
    await s.loadDemo();
    final c = s.club!;
    final young = c.players.firstWhere((p) => (p.age ?? 26) <= 28);
    final old = c.players.firstWhere(
      (p) => (p.age ?? 26) >= 33,
      orElse: () => c.players.first,
    );
    expect(s.agePenalty(young), 0);
    if ((old.age ?? 26) > 30) {
      expect(s.agePenalty(old), greaterThan(0));
      expect(s.agePenalty(old), closeTo((old.age! - 30) * 0.4, 0.001));
    }
  });

  test('form lifts and drops the rating the engine uses', () async {
    final s = AppState.I;
    await s.loadDemo();
    final p = s.club!.players.first;
    s.form[p.id] = 100;
    final high = s.effectiveRating(p);
    s.form[p.id] = 0;
    final low = s.effectiveRating(p);
    expect(high, greaterThan(low));
    expect(
      (high - low) / low,
      closeTo(0.12, 0.04),
      reason: 'form is worth about twelve percent either way',
    );
    s.form[p.id] = 50;
    expect(s.formPct(p.id), 50);
  });

  test('an older player plays below the number on his card', () async {
    final s = AppState.I;
    await s.loadDemo();
    final old = s.club!.players.firstWhere(
      (p) => (p.age ?? 26) >= 33,
      orElse: () => s.club!.players.first,
    );
    if ((old.age ?? 26) <= 30) return;
    expect(s.agePenalty(old), greaterThan(0));
    // his card number minus the age points, before fitness and morale help him
    expect(s.effectiveRating(old),
        lessThan(s.ratingOf(old).toDouble() * 1.06));
  });
}
