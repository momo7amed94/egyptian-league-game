import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/news.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String name(int id, bool arabic) => arabic ? 'نادي $id' : 'Club $id';

  test('every line of the paper comes from a number that exists', () {
    final items = leagueNewsFrom(
      round: 7,
      scores: const [
        NewsScore(homeId: 1, awayId: 2, homeGoals: 4, awayGoals: 0),
        NewsScore(homeId: 3, awayId: 4, homeGoals: 1, awayGoals: 1),
      ],
      table: const [
        NewsRow(clubId: 1, points: 19, played: 7),
        NewsRow(clubId: 3, points: 15, played: 7),
      ],
      scorers: const [
        NewsPlayer(nameAr: 'أحمد', nameEn: 'Ahmed', value: 9),
        NewsPlayer(nameAr: 'سامي', nameEn: 'Samy', value: 6),
      ],
      assists: const [
        NewsPlayer(nameAr: 'كريم', nameEn: 'Karim', value: 5),
      ],
      runOfGoals: const [
        NewsPlayer(nameAr: 'أحمد', nameEn: 'Ahmed', value: 3),
      ],
      cleanSheetRun: 2,
      deals: const [
        NewsDeal(
          playerAr: 'محمد',
          playerEn: 'Mohamed',
          amount: 1250000,
          fromAr: 'نادي 2',
          fromEn: 'Club 2',
          toAr: 'نادي 1',
          toEn: 'Club 1',
        ),
      ],
      clubName: name,
      cupRound: 2,
    );

    final round = items.firstWhere((i) => i.kind == 'round');
    expect(round.titleAr, contains('7'));
    expect(round.bodyAr, contains('2 ماتشات')); // two matches
    expect(round.bodyAr, contains('6 هدف')); // 4 + 0 + 1 + 1
    expect(round.bodyAr, contains('نادي 1')); // the biggest score

    final table = items.firstWhere((i) => i.kind == 'table');
    expect(table.bodyAr, contains('19'));
    expect(table.bodyAr, contains('4')); // the gap to second

    final scorer = items.firstWhere((i) => i.kind == 'scorers');
    expect(scorer.titleAr, contains('أحمد'));
    expect(scorer.bodyAr, contains('9'));

    final deal = items.firstWhere((i) => i.kind == 'transfer');
    expect(deal.bodyAr, contains('1,250,000'));

    expect(items.where((i) => i.kind == 'cup'), hasLength(1));
  });

  test('an empty season makes no paper at all', () {
    final items = leagueNewsFrom(
      round: null,
      scores: const [],
      table: const [],
      scorers: const [],
      assists: const [],
      runOfGoals: const [],
      cleanSheetRun: 0,
      deals: const [],
      clubName: name,
    );
    expect(items, isEmpty);
  });

  test('a run of one match is not news, and no champion is not a headline', () {
    final items = leagueNewsFrom(
      round: null,
      scores: const [],
      table: const [],
      scorers: const [
        NewsPlayer(nameAr: 'أحمد', nameEn: 'Ahmed', value: 1),
      ],
      assists: const [],
      runOfGoals: const [
        NewsPlayer(nameAr: 'أحمد', nameEn: 'Ahmed', value: 1),
      ],
      cleanSheetRun: 1,
      deals: const [],
      clubName: name,
    );
    expect(items.where((i) => i.kind == 'run'), isEmpty);
    expect(items.where((i) => i.kind == 'cup'), isEmpty);
    expect(items, hasLength(1)); // the scorer line only
  });

  test('the app builds the paper from the season it played', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.results.clear();
    s.playerGoals.clear();
    s.recentDeals.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
    var guard = 0;
    while (guard++ < 40) {
      s.seasonStart = DateTime.now().subtract(
        Duration(days: AppState.prepDays + 7 * (s.currentRound - 1) + 1),
      );
      if (s.myFixture != null && s.matchDue) break;
      if (s.currentRound >= AppState.leagueRounds) break;
      s.currentRound++;
    }
    expect(s.syncToNow(), 1);
    final items = s.leagueNews;
    expect(items, isNotEmpty);
    final round = items.firstWhere((i) => i.kind == 'round');
    expect(round.titleAr, contains('${s.currentRound - 1}'));
    // the table line always carries the real leader's points
    final table = items.firstWhere((i) => i.kind == 'table');
    expect(table.bodyAr, contains('${s.table.first.points}'));
  });
}
