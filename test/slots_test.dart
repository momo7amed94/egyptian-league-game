import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> fresh() async {
    final s = AppState.I;
    await s.loadDemo();
    for (var i = 0; i < 6; i++) {
      s.sessions[i] = null;
    }
    s.budget = 60000000;
    s.trainingLevel = 2;
    return s;
  }

  test('six slots: four open, the fifth with level 1, the sixth with level 2',
      () async {
    final s = await fresh();
    s.trainingLevel = 0;
    expect(s.trainingSlotsAvailable, 4);
    s.trainingLevel = 1;
    expect(s.trainingSlotsAvailable, 5);
    s.trainingLevel = 2;
    expect(s.trainingSlotsAvailable, 6);
  });

  test('one coach, one player, and no player in two sessions', () async {
    final s = await fresh();
    final gk = s.club!.players.firstWhere((p) => p.grp == 'GK');
    final def = s.club!.players.firstWhere((p) => p.grp == 'DEF');
    expect(s.startTraining(0, gk), isNull);
    expect(s.startTraining(1, gk), 'BUSY', reason: 'he is already with a coach');
    final mid = s.club!.players.firstWhere((p) => p.grp == 'MID');
    expect(s.startTraining(1, mid), 'POS', reason: 'slot 1 is the defence coach');
    expect(s.startTraining(1, def), isNull);
    expect(s.startTraining(4, gk), 'BUSY', reason: 'already in a session');
    expect(s.startTraining(0, def), 'SLOT', reason: 'the coach is busy');
  });

  test('a session costs 1% of the value, never below 30k or above 250k',
      () async {
    final s = await fresh();
    final p = s.club!.players.first;
    final cost = s.sessionCostFor(p);
    expect(cost, greaterThanOrEqualTo(30000));
    expect(cost, lessThanOrEqualTo(250000));
    final before = s.budget;
    expect(s.startTraining(4, p), isNull);
    expect(s.budget, before - cost);
  });

  test('repeating a player in one day is worth less every time', () async {
    final s = await fresh();
    final p = s.club!.players.first;
    final first = s.sessionPointsFor(p);
    s.sessions[4] = null;
    expect(s.startTraining(4, p), isNull);
    s.sessions[4] = null;
    final second = s.sessionPointsFor(p);
    expect(second, lessThan(first));
    s.sessions[5] = null;
    expect(s.startTraining(5, p), isNull);
    s.sessions[5] = null;
    expect(s.sessionPointsFor(p), lessThan(second));
  });

  test('the empty-session notice is raised once a day', () {
    final a = GameNotices.emptyTraining('2026-12-17');
    final b = GameNotices.emptyTraining('2026-12-18');
    expect(a.key, isNot(b.key));
    expect(a.route, 'training');
    expect(a.bodyAr, contains('فاضية'));
  });
}
