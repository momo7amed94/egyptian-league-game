import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the analyst reads the opponent from numbers the app already holds',
    () async {
      final s = AppState.I;
      await s.loadDemo();
      s.fillLineupByPosition();
      final opp = s.clubs.firstWhere((c) => c.id != s.club!.id);

      final strong = s.strongestOf(opp);
      expect(strong, hasLength(3));
      expect(
        strong.first.rating! >= strong.last.rating!,
        isTrue,
        reason: 'strongest first',
      );

      final weak = s.weakestLineOf(opp, human: false);
      final lines = s.lineStrengthsFor(opp, human: false);
      expect(
        weak.value,
        lessThanOrEqualTo(
          [lines.def, lines.mid, lines.att].reduce((a, b) => a < b ? a : b),
        ),
      );

      final gap = s.depthGapOf(opp);
      expect(gap, greaterThanOrEqualTo(0));
      expect(gap, lessThan(opp.players.length));

      // the same read works on my own squad
      expect(s.strongestOf(s.club!), hasLength(3));
      expect(s.weakestLineOf(s.club!, human: true).value, greaterThan(0));
    },
  );
}
