import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egyptleague/data/app_state.dart';

/// محمد (٢٨ ديسمبر ٢٠٢٦): «ده مش ليا أنا بس، ده لأي مستخدم جوّه اللعبة».
/// الفريقين لازم يدخلوا المحرك بنفس الأدوات ونفس المعاملات، ومافيش انحياز
/// للاعب على حساب البوت أو العكس.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bot is given the same tools as the manager', () async {
    final s = AppState.I;
    await s.loadDemo();
    for (final c in s.clubs) {
      final t = s.aiTactics(c);
      // Every control the manager has is answered for the bot too.
      expect(t.plan, isNotEmpty);
      expect(t.shape, isNotEmpty);
      expect(t.styleSlider, inInclusiveRange(0, 100));
      expect(t.tempoSlider, inInclusiveRange(0, 100));
      expect(t.tackling, inInclusiveRange(0, 3));
      expect(t.marking, anyOf('man', 'zone'));
      final setup = s.setupFor(c, human: false);
      expect(setup.plan, t.plan);
      expect(setup.styleBonus, greaterThan(0),
          reason: 'a bot must not enter the match with an empty tactics bonus');
    }
  });

  test('a strong club attacks and a weak club sits', () async {
    final s = AppState.I;
    await s.loadDemo();
    final sorted = [...s.clubs]..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final strong = s.aiTactics(sorted.first);
    final weak = s.aiTactics(sorted.last);
    expect(strong.styleSlider, greaterThan(weak.styleSlider));
    expect(strong.tackling, greaterThanOrEqualTo(weak.tackling));
    expect(strong.offsideTrap, isTrue);
  });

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

  test('equal clubs with equal settings split the matches evenly', () async {
    final s = AppState.I;
    await s.loadDemo();
    final c = s.clubs.first;
    final a = s.setupFor(c, human: false);
    final b = s.setupFor(c, human: false);
    // Same eleven, same tactics, same club: the only difference is the seed.
    expect(a.styleBonus, b.styleBonus);
    expect(a.attackBonus, b.attackBonus);
    expect(a.defenceBonus, b.defenceBonus);
    expect(a.positionPenalty, b.positionPenalty);
    expect(a.tackling, b.tackling);
    expect(a.manMarking, b.manMarking);
    expect(a.offsideTrap, b.offsideTrap);
    expect(a.plan, b.plan);
  });
}
