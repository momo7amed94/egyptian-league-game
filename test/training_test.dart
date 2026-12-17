import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the coach lifts his own line faster, and the training ground helps', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    s.trainingFocus = 'FWD';
    s.progress.clear();
    s.boosts.clear();

    // one round of training
    s.seasonStart = DateTime.now().subtract(const Duration(days: AppState.prepDays + 1));
    s.currentRound = 1;
    s.results.clear();
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
      s.syncToNow();

    final fwd = club.players.where((p) => p.grp == 'FWD' && !s.injured(p.id)).toList();
    final def = club.players.where((p) => p.grp == 'DEF' && !s.injured(p.id)).toList();
    final fwdGain = fwd.map((p) => s.progress[p.id] ?? 0).reduce((a, b) => a + b) / fwd.length;
    final defGain = def.map((p) => s.progress[p.id] ?? 0).reduce((a, b) => a + b) / def.length;
    expect(fwdGain, greaterThan(defGain));

    // a better training ground makes every session worth more
    final before = fwdGain;
    s.trainingLevel = 3;
    s.progress.clear();
    s.lastPlayedDay = null;
    s.seasonStart = DateTime.now().subtract(const Duration(days: AppState.prepDays + 2));
    s.currentRound = 2;
    s.fillLineupByPosition();
      s.syncToNow();
    final after = fwd.map((p) => s.progress[p.id] ?? 0).reduce((a, b) => a + b) / fwd.length;
    expect(after, greaterThan(before));
  });

  test('upgrading the training ground changes the level the screen shows', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 50000000;
    s.trainingLevel = 0;
    s.trainingBuildDays = 0;
    expect(s.trainingQuality, 1.0);
    expect(s.startUpgrade('training'), isNull);
    expect(s.trainingBuildDays, greaterThan(0));
    // one day passes with the round
    s.seasonStart = DateTime.now().subtract(const Duration(days: AppState.prepDays + 1));
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
      s.syncToNow();
    expect(s.trainingLevel, 1);
    expect(s.trainingQuality, closeTo(1.10, 0.0001));
  });
}
