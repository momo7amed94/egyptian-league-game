import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egyptleague/data/app_state.dart';

TeamSetup side(int id, {double? def, double? mid, double? att}) => TeamSetup(
  clubId: id,
  nameAr: 'فريق $id',
  nameEn: 'Team $id',
  squadRating: 62,
  xiRating: 62,
  defRating: def,
  midRating: mid,
  attRating: att,
);

List<PlayerPick> squad(int base) => [
  for (var i = 0; i < 11; i++)
    PlayerPick(
      'p$base$i',
      'لاعب $i',
      'P$i',
      i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')),
      62,
    ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a stronger front line scores more than a stronger back line', () {
    ({int goals, int against}) play(double? def, double? att) {
      var g = 0, a = 0;
      for (var round = 1; round <= 60; round++) {
        final r = simulateMatch(
          home: side(1, def: def, att: att),
          away: side(2),
          round: round,
          homeSquad: squad(1),
          awaySquad: squad(2),
          refereeStrictness: 2,
        );
        g += r.homeGoals;
        a += r.awayGoals;
      }
      return (goals: g, against: a);
    }

    final attacking = play(null, 70);
    final defensive = play(70, null);
    expect(
      attacking.goals,
      greaterThan(defensive.goals),
      reason: 'the front line decides what a side scores',
    );
    expect(
      defensive.against,
      lessThan(attacking.against),
      reason: 'the back line decides what it concedes',
    );
  });

  test(
    'the lines are computed from the eleven, the shape and the orders',
    () async {
      final s = AppState.I;
      await s.loadDemo();
      final c = s.club!;
      s.fillLineupByPosition();
      final base = s.lineStrengthsFor(c, human: true);
      expect(base.def, greaterThan(0));
      expect(base.mid, greaterThan(0));
      expect(base.att, greaterThan(0));

      s.setFormation('5-3-2');
      s.fillLineupByPosition();
      final deep = s.lineStrengthsFor(c, human: true);
      expect(deep.def, isNot(base.def), reason: 'the shape moves the back line');

      s.setFormation('4-3-3');
      s.fillLineupByPosition();
      final high = s.lineStrengthsFor(c, human: true);
      expect(high.att, isNot(deep.att), reason: 'three up front is not two');

      s.setLineAttack('drop_deep');
      final pulled = s.lineStrengthsFor(c, human: true);
      expect(
        pulled.att,
        lessThan(high.att),
        reason: 'the front line drops back',
      );

      s.setLineDef('attacking_fb');
      final pushing = s.lineStrengthsFor(c, human: true);
      expect(
        pushing.def,
        lessThan(pulled.def),
        reason: 'the full-backs push up',
      );
    },
  );
}
