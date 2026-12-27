import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';

/// محمد (٢٨ ديسمبر ٢٠٢٦): شاشات التكتيك لازم «تحكم نتيجة كبيرة من المباراة».
/// القرار: فرق ٢٠–٢٥٪ على الأقل بين أحسن تكتيك وأسوأه. التيست ده بيقفل الرقم:
/// أي تعديل في المستقبل يقلّل الأثر هيفشل هنا.
List<PlayerPick> _xi(int rating) => List.generate(
      11,
      (i) => PlayerPick('p$i', 'لاعب $i', 'P$i',
          i == 0 ? 'GK' : (i <= 4 ? 'DEF' : (i <= 8 ? 'MID' : 'FWD')), rating),
    );

({double gf, double ga}) _run({
  double styleBonus = 0,
  double attackBonus = 0,
  double defenceBonus = 0,
  String press = 'mid',
  String tactic = 'balanced',
  String plan = 'passing',
  int n = 400,
}) {
  var gf = 0, ga = 0;
  for (var round = 1; round <= n; round++) {
    final r = simulateMatch(
      home: TeamSetup(
          clubId: 1,
          nameAr: 'أ',
          nameEn: 'A',
          squadRating: 60,
          xiRating: 60,
          attRating: 60,
          midRating: 60,
          defRating: 60,
          styleBonus: styleBonus,
          attackBonus: attackBonus,
          defenceBonus: defenceBonus,
          press: press,
          tactic: tactic,
          plan: plan),
      away: TeamSetup(
          clubId: 2,
          nameAr: 'ب',
          nameEn: 'B',
          squadRating: 60,
          xiRating: 60,
          attRating: 60,
          midRating: 60,
          defRating: 60),
      round: round,
      homeSquad: _xi(60),
      awaySquad: _xi(60),
    );
    gf += r.homeGoals;
    ga += r.awayGoals;
  }
  return (gf: gf / n, ga: ga / n);
}

void main() {
  test('the tactics screens decide a big part of the result', () {
    final neutral = _run();
    final best = _run(
        styleBonus: 2.5,
        attackBonus: 5,
        defenceBonus: -4,
        press: 'high',
        tactic: 'attacking',
        plan: 'counter');
    final worst = _run(
        styleBonus: 1.0,
        attackBonus: -5,
        defenceBonus: 4,
        press: 'low',
        tactic: 'defensive',
        plan: 'longball');
    final avg = (neutral.gf + neutral.ga) / 2;
    final swing =
        ((best.gf - best.ga) - (worst.gf - worst.ga)) / avg * 100;
    expect(swing, greaterThanOrEqualTo(20.0),
        reason: 'tactics only move $swing% of the score — too small');
  });

  test('a plan alone is worth at least a tenth of the score', () {
    final neutral = _run();
    final strongPlan = _run(styleBonus: 2.5, plan: 'counter');
    final weakPlan = _run(styleBonus: 1.0, plan: 'longball');
    final avg = (neutral.gf + neutral.ga) / 2;
    final swing =
        ((strongPlan.gf - strongPlan.ga) - (weakPlan.gf - weakPlan.ga)) /
            avg *
            100;
    expect(swing, greaterThanOrEqualTo(10.0),
        reason: 'the plan cards only move $swing% of the score');
  });

  test('no tactic turns an underdog into the favourite', () {
    // A side five rating points weaker, fully maxed on tactics, must still
    // lose more than it wins against a neutral stronger side.
    var wins = 0, losses = 0;
    for (var round = 1; round <= 300; round++) {
      final r = simulateMatch(
        home: TeamSetup(
            clubId: 1,
            nameAr: 'أ',
            nameEn: 'A',
            squadRating: 60,
            xiRating: 60,
            attRating: 60,
            midRating: 60,
            defRating: 60,
            styleBonus: 2.5,
            attackBonus: 5,
            defenceBonus: -4,
            press: 'high',
            tactic: 'attacking',
            plan: 'counter'),
        away: TeamSetup(
            clubId: 2,
            nameAr: 'ب',
            nameEn: 'B',
            squadRating: 65,
            xiRating: 65,
            attRating: 65,
            midRating: 65,
            defRating: 65),
        round: round,
        homeSquad: _xi(60),
        awaySquad: _xi(65),
        neutral: true,
      );
      if (r.homeGoals > r.awayGoals) wins++;
      if (r.homeGoals < r.awayGoals) losses++;
    }
    expect(losses, greaterThan(wins),
        reason: 'tactics beat squad strength: $wins wins vs $losses losses');
  });
}
