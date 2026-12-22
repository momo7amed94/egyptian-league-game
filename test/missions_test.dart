import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/missions.dart';

void main() {
  test('a brand new season has nothing to claim', () {
    final views = buildMissionViews(const MissionStats(), <String>{});
    expect(views.length, missionDefs.length);
    expect(claimableCount(views), 0);
    expect(claimedTotal(views), 0);
    for (final v in views) {
      expect(v.done, isFalse);
      expect(v.progress, 0);
    }
  });

  test('progress is read straight off the season numbers', () {
    const stats = MissionStats(
      played: 6,
      wins: 3,
      draws: 1,
      losses: 2,
      goalsFor: 11,
      goalsAgainst: 7,
      cleanSheets: 3,
      bestUnbeaten: 4,
      bought: 1,
      sold: 0,
      devSpent: 5,
      cupRound: 3,
      rank: 1,
      topStreak: 3, // قمة الجدول بقت ٣ جولات متصلة (قرار ٢٢ ديسمبر)
    );
    final views = buildMissionViews(stats, <String>{});
    final byId = {for (final v in views) v.def.id: v};

    expect(byId['win1']!.done, isTrue);
    expect(byId['win3']!.done, isTrue);
    expect(byId['clean3']!.done, isTrue);
    expect(byId['goals10']!.done, isTrue);
    expect(byId['unbeaten5']!.done, isFalse); // best streak is 4
    expect(byId['top1']!.done, isTrue);
    expect(byId['buy1']!.done, isTrue);
    expect(byId['sell1']!.done, isFalse);
    expect(byId['dev5']!.done, isTrue);
    expect(byId['cupqf']!.done, isTrue);
    expect(byId['cupsf']!.done, isFalse);
    expect(byId['cupwin']!.done, isFalse);
    expect(byId['goals30']!.done, isFalse);

    // 1+3+3+10+1+1+5+3 all reached
    expect(claimableCount(views), 8);
  });

  test('being first with no match played pays nothing', () {
    const stats = MissionStats(rank: 1);
    final views = buildMissionViews(stats, <String>{});
    final top = views.firstWhere((v) => v.def.id == 'top1');
    expect(top.done, isFalse);
    expect(top.raw, 0);
  });

  test('progress never runs past the target', () {
    const stats = MissionStats(goalsFor: 40, wins: 12, bestUnbeaten: 14);
    final views = buildMissionViews(stats, <String>{});
    final goals10 = views.firstWhere((v) => v.def.id == 'goals10');
    expect(goals10.raw, 40);
    expect(goals10.progress, 10);
    expect(goals10.ratio, 1);
  });

  test('a claimed reward stops being claimable and counts once', () {
    const stats = MissionStats(wins: 3, goalsFor: 10);
    final views = buildMissionViews(stats, {'win1', 'win3'});
    final win1 = views.firstWhere((v) => v.def.id == 'win1');
    expect(win1.done, isTrue);
    expect(win1.claimed, isTrue);
    expect(win1.claimable, isFalse);
    expect(claimedTotal(views), 150000 + 400000);
    expect(claimableCount(views), 1); // goals10 still open
  });

  test('every mission id is unique and every reward is positive', () {
    final ids = missionDefs.map((m) => m.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final m in missionDefs) {
      expect(m.reward, greaterThan(0));
      expect(m.target, greaterThan(0));
    }
  });
}
