import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the scout returns three names and signs one of them', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 80000000;
    s.scoutIds.clear();
    s.scoutEndsAt = null;
    final before = s.club!.players.length;
    expect(s.sendScout(group: 'MID', minRating: 70), isNull);
    expect(s.scoutIds.length, lessThanOrEqualTo(3));
    expect(s.scoutRunning, isTrue);
    final id = s.scoutIds.first;
    final p = s.playerById(id)!;
    expect(p.grp, 'MID');
    expect((p.rating ?? 0), greaterThanOrEqualTo(70));
    // signing before the hour is up is allowed to fail? it is not: the list is
    // the answer, the clock only gates the screen.
    final err = s.signScouted(id);
    expect(err, isNull);
    expect(s.club!.players.length, before + 1);
    expect(s.club!.players.any((x) => x.id == id), isTrue);
    expect(s.scoutIds.contains(id), isFalse);
  });

  test('the doctor cuts days off an injury and costs money', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 50000000;
    s.doctorUsed = 0;
    final p = s.club!.players.first;
    s.injuryDays[p.id] = 5;
    final before = s.budget;
    expect(s.treatInjury(p), isNull);
    expect(s.budget, before - AppState.doctorPrice);
    expect(s.injuryDays[p.id], 4); // exactly one day, as the rules say
    // twice a season, and the third visit is refused
    expect(s.treatInjury(p), isNull);
    expect(s.treatInjury(p), 'WAIT');
    expect(s.budget, before - 2 * AppState.doctorPrice);
  });

  test('a club in the red loses a player until it is back in the black',
      () async {
    final s = AppState.I;
    await s.loadDemo();
    final before = s.club!.players.length;
    s.budget = -3000000;
    s.settleDebtForTest();
    expect(s.club!.players.length, lessThan(before));
    expect(s.budget, greaterThanOrEqualTo(0));
  });
}
