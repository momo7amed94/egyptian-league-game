import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the cup is the twenty league clubs, two legs to the final', () async {
    final s = AppState.I;
    await s.loadDemo();
    final leagueIds = s.clubs.map((c) => c.id).toSet();
    expect(leagueIds.length, 20);

    // the opening round: four ties and twelve clubs straight through
    final opening = s.tiesForRound(0);
    expect(opening.length, 4, reason: 'four preliminary ties');
    expect(s.openingCupByes.length, 12, reason: 'twelve clubs go straight in');
    for (final t in opening) {
      expect(leagueIds.contains(t.homeId), isTrue);
      expect(leagueIds.contains(t.awayId), isTrue);
    }

    // every round is two legs except the final, which is one match
    for (var r = 0; r < 4; r++) {
      final ties = s.tiesForRound(r);
      if (ties.isEmpty) continue;
      for (final t in ties) {
        expect(t.twoLegs, isTrue, reason: 'round $r is two legs');
      }
    }

    // no cup day carries a league round
    for (final d in AppState.cupDays) {
      final label = s.calendarDays[AppState.prepDays + d - 1].$2;
      expect(label.contains('الجولة'), isFalse,
          reason: 'day $d belongs to the cup only');
    }
  });
}
