import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a third-yellow ban cannot be appealed', () async {
    final s = AppState.I;
    await s.loadDemo();
    final p = s.club!.players.first;
    s.banDays[p.id] = 1;
    s.thirdYellowBan.add(p.id);
    expect(s.useLawyer(p.id), 'NOAPPEAL');
    expect(s.banDays[p.id], 1, reason: 'the ban stands');
    expect(s.lawyerLeft, AppState.lawyerLimit, reason: 'no use was spent');
  });

  test('one appeal a season per player', () async {
    final s = AppState.I;
    await s.loadDemo();
    final p = s.club!.players.first;
    s.banDays[p.id] = 2;
    expect(s.useLawyer(p.id), isNull);
    expect(s.banDays[p.id], 1);
    s.banDays[p.id] = 2; // a second ban later in the season
    expect(s.useLawyer(p.id), 'APPEALED');
    expect(s.banDays[p.id], 2);
  });

  test('a red-card ban is appealable and the reason clears', () async {
    final s = AppState.I;
    await s.loadDemo();
    final p = s.club!.players.first;
    s.banDays[p.id] = 2;
    s.thirdYellowBan.add(p.id); // had a third-yellow ban earlier
    s.thirdYellowBan.remove(p.id); // a red now replaces it
    expect(s.useLawyer(p.id), isNull);
    expect(s.appealed.contains(p.id), isTrue);
  });
}
