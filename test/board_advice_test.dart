import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/board_advice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a healthy, funded club gets no line about injuries or money', () {
    final lines = boardAdvice(
      const BoardInput(
        nextRound: 5,
        opponentAr: 'الأهلي',
        opponentEn: 'Al Ahly',
        atHome: true,
        opponentPosition: 2,
        starters: 11,
        squadSize: 25,
        availableMoney: 5000000,
        position: 3,
        clubsInLeague: 21,
        points: 10,
      ),
    );
    expect(lines.map((l) => l.kind), containsAll(['fixture', 'table']));
    expect(lines.map((l) => l.kind), isNot(contains('money')));
    expect(lines.map((l) => l.kind), isNot(contains('fitness')));
    final fixture = lines.firstWhere((l) => l.kind == 'fixture');
    expect(fixture.textAr, contains('الأهلي'));
    expect(fixture.textAr, contains('ملعبنا'));
    expect(fixture.textAr, contains('2'));
  });

  test('each line is a fact that exists, with its own number', () {
    final lines = boardAdvice(
      const BoardInput(
        injured: 2,
        suspended: 1,
        reservedMoney: 1500000,
        availableMoney: 250000,
        shortPositions: ['الدفاع'],
        starters: 9,
        squadSize: 18,
        campActive: true,
        position: 12,
        clubsInLeague: 21,
        points: 6,
      ),
    );
    final kinds = lines.map((l) => l.kind).toList();
    expect(kinds, containsAll(['squad', 'fitness', 'money', 'table']));
    expect(
      lines.firstWhere((l) => l.kind == 'fitness').textAr,
      contains('مصاب'),
    );
    expect(
      lines.firstWhere((l) => l.kind == 'money').textAr,
      contains('1,500,000'),
    );
    expect(lines.firstWhere((l) => l.kind == 'squad').textAr, contains('الدفاع'));
  });

  test('nothing at all when there is nothing to say', () {
    // a full eleven with no other fact to report: the president says nothing
    expect(boardAdvice(const BoardInput(starters: 11)), isEmpty);
    // an empty eleven is itself a fact, so it does get a line
    expect(boardAdvice(const BoardInput()), hasLength(1));
  });

  test('the club state produces real lines, never a made-up one', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    final lines = s.boardAdviceLines;
    expect(lines, isNotEmpty);
    // every line is a sentence with content
    for (final l in lines) {
      expect(l.textAr.trim(), isNotEmpty);
      expect(l.textEn.trim(), isNotEmpty);
    }
    // the table line carries the club's real position and points
    final table = lines.where((l) => l.kind == 'table');
    if (table.isNotEmpty) {
      final rows = s.table;
      final at = rows.indexWhere((r) => r.clubId == s.club!.id);
      expect(table.first.textAr, contains('${at + 1}'));
      expect(table.first.textAr, contains('${rows[at].points}'));
    }
  });
}
