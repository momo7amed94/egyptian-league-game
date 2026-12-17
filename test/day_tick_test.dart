import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/engine/engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('training and building move on every day, before any match is played', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.seasonStart = DateTime.now();
    s.lastTickDayNo = 0;
    s.progress.clear();
    s.devPoints = 0;
    s.trainingLevel = 0;
    s.trainingBuildDays = 0;
    s.budget = 50000000;
    expect(s.startUpgrade('training'), isNull);
    // two calendar days pass with no match played at all
    s.seasonStart = DateTime.now().subtract(const Duration(days: 2));
    s.syncToNow();
    expect(s.devPoints, greaterThanOrEqualTo(2));
    expect(s.progress.values.any((v) => v > 0), isTrue);
    expect(s.trainingLevel, 1);
  });

  test('foreign signings land in the market every few rounds', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.foreignPlayers.clear();
    s.market.clear();
    s.currentRound = 1;
    s.lastForeignRound = 0;
    s.lastTickDayNo = 0;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 1));
    s.syncToNow();
    expect(s.foreignPlayers, isEmpty);
    s.currentRound = AppState.foreignEveryRounds + 1;
    s.lastTickDayNo = 0;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 2));
    s.syncToNow();
    expect(s.foreignPlayers, isNotEmpty);
    expect(s.market.where((l) => l.clubId == -2).length,
        s.foreignPlayers.length);
    for (final id in s.foreignPlayers.keys) {
      expect(s.playerById(id), isNotNull);
    }
  });

  test('the timeline carries attacks and tackles and ends at full time', () {
    List<PlayerPick> xi(int rating) => List.generate(
        11,
        (i) => PlayerPick('p$i', 'لاعب$i', 'Player$i',
            i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')), rating));
    var attacks = 0;
    var tackles = 0;
    for (var round = 1; round <= 20; round++) {
      final r = simulateMatch(
        home: const TeamSetup(
            clubId: 1, nameAr: 'أ', nameEn: 'A', squadRating: 75, xiRating: 75),
        away: const TeamSetup(
            clubId: 2, nameAr: 'ب', nameEn: 'B', squadRating: 75, xiRating: 75),
        round: round,
        homeSquad: xi(75),
        awaySquad: xi(75),
      );
      attacks += r.events.where((e) => e.type == 'attack').length;
      tackles += r.events.where((e) => e.type == 'tackle').length;
      expect(r.events.first.type, 'kickoff');
      expect(r.events.last.type, 'fulltime');
    }
    expect(attacks, greaterThan(100));
    expect(tackles, greaterThan(50));
  });
}
