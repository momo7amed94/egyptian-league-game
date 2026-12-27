import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egyptleague/data/app_state.dart';

/// المحرك متماثل: فريقين متطابقين بنفس الإعدادات لازم يقسموا الماتشات بالتساوي.
/// التيست ده بيقفل التناظر — مش بيغيّر أي سلوك في اللعبة.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('two identical sides split 600 matches evenly', () async {
    final s = AppState.I;
    await s.loadDemo();
    final c = s.clubs.first;
    final setup = s.setupFor(c, human: false);
    final picks = c.byRating
        .take(11)
        .map((p) => PlayerPick(p.id, p.ar, p.en, p.grp, p.rating ?? 50))
        .toList();
    var w = 0, d = 0, l = 0;
    for (var round = 1; round <= 600; round++) {
      final r = simulateMatch(
        home: setup,
        away: setup,
        round: round,
        homeSquad: picks,
        awaySquad: picks,
        neutral: true,
      );
      if (r.homeGoals > r.awayGoals) {
        w++;
      } else if (r.homeGoals == r.awayGoals) {
        d++;
      } else {
        l++;
      }
    }
    final winPct = w / 6;
    final lossPct = l / 6;
    // ignore: avoid_print
    print('IDENTICAL W=$w D=$d L=$l win%=${winPct.toStringAsFixed(1)}');
    expect((winPct - lossPct).abs(), lessThan(8.0),
        reason: 'the same team with the same settings must not be favoured: '
            '$winPct% wins vs $lossPct% losses');
  });
}
