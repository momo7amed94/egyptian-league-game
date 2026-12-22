import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/round.dart';
import 'package:egypt_engine/market_day.dart';
import 'package:egyptleague/data/app_state.dart';

List<PlayerPick> eleven(int base) => [
      for (var i = 0; i < 11; i++)
        PlayerPick('p$i', 'لاعب $i', 'Player $i',
            i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')), base),
    ];

TeamSetup setup(int id, double rating) => TeamSetup(
      clubId: id,
      nameAr: 'نادي $id',
      nameEn: 'Club $id',
      squadRating: rating,
      xiRating: rating,
      human: true,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('جولة كاملة: ٢١ فريق بتشكيلات كاملة وناقصة وفاضية', () {
    // ٢١ فريق: ١١ كاملين، ٥ ناقصين (٧ لاعبين)، ٥ فاضيين.
    final clubs = <int, ClubRoundInput>{};
    for (var id = 1; id <= 21; id++) {
      final rating = 45.0 + id;
      final squad = id <= 11
          ? eleven(rating.round())
          : (id <= 16 ? eleven(rating.round()).take(7).toList() : const <PlayerPick>[]);
      clubs[id] = ClubRoundInput(
        clubId: id,
        setup: setup(id, squad.isEmpty ? 0 : rating),
        squad: squad,
      );
    }
    // ١٠ ماتشات + فريق واحد بيرتاح
    final fixtures = <Fixture>[];
    for (var i = 1; i <= 20; i += 2) {
      fixtures.add(Fixture(1, i, i + 1));
    }
    final results = simulateRound(
      RoundInput(round: 1, fixtures: fixtures, clubs: clubs),
    );

    expect(results, hasLength(10), reason: 'كل ماتشات الجولة بتتحسب');
    var goals = 0;
    var minRating = 10.0;
    var maxRating = 0.0;
    var ratedPlayers = 0;
    for (final r in results) {
      goals += r.homeGoals + r.awayGoals;
      expect(r.homeGoals.isNaN || r.awayGoals.isNaN, isFalse);
      for (final v in r.ratings.values) {
        expect(v.isNaN, isFalse);
        if (v < minRating) minRating = v;
        if (v > maxRating) maxRating = v;
        ratedPlayers++;
      }
    }
    // كل اللي لعبوا ليهم تقييم
    expect(ratedPlayers, greaterThan(0));
    // التقييمات في المدى
    expect(minRating, greaterThanOrEqualTo(4.0));
    expect(maxRating, lessThanOrEqualTo(10.0));

    // السوق: ١٢ على القائمة، اتباع ٢ ← ٢ تعويض + ٢ جديد
    final refresh = marketRoundRefresh(listed: 12, sold: 2);
    expect(refresh.total, 4);

    // أرقام التقرير
    // ignore: avoid_print
    print('REPORT matches=${results.length} goals=$goals '
        'avg=${(goals / results.length).toStringAsFixed(2)} '
        'rated=$ratedPlayers minRating=$minRating maxRating=$maxRating '
        'marketRefresh=${refresh.total}');
  });

  test('الودية: بتخصم ١٠٬٠٠٠ وبتدي تطوير لأفضل ٥ لاعبين', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    final before = s.budget;
    final foe = s.friendlyOpponents.first;
    final res = s.playFriendly(foe.id);
    expect(res, isNotNull, reason: 'الودية بتتلعب');
    expect(before - s.budget, AppState.friendlyPrice);
    // أحسن ٥ بتقييم المباراة ليهم تطوير
    final targets = s.friendlyDevelopTargets(res!);
    expect(targets, hasLength(AppState.friendlyDevelopCount));
    for (final id in targets) {
      expect(s.friendlyGain[id] ?? 0, greaterThan(0));
    }
  });
}
