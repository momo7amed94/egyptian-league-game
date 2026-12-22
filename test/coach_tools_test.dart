import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/economy.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the doctor and the lawyer cut one day, and only twice a season',
    () async {
      final s = AppState.I;
      await s.loadDemo();
      final p = s.club!.players.first;
      s.injuryDays[p.id] = 3;
      s.banDays[p.id] = 2;
      final before = s.budget;

      expect(s.useDoctor(p.id), isNull);
      expect(s.injuryDays[p.id], 2);
      expect(s.budget, before - Economy.doctorPrice);
      expect(s.doctorLeft, AppState.doctorLimit - 1);

      expect(s.useLawyer(p.id), isNull);
      expect(s.banDays[p.id], 1);
      expect(s.lawyerLeft, AppState.lawyerLimit - 1);

      // a healthy, clean player is not a target
      final fit = s.club!.players[1];
      expect(s.useDoctor(fit.id), 'FIT');
      expect(s.useLawyer(fit.id), 'CLEAN');

      // the season limit holds
      s.injuryDays[p.id] = 3;
      s.useDoctor(p.id);
      expect(s.doctorLeft, 0);
      s.injuryDays[p.id] = 3;
      expect(s.useDoctor(p.id), 'LIMIT');
      expect(s.injuryDays[p.id], 3, reason: 'a refused use changes nothing');
    },
  );

  test('the camp costs money and lasts one round', () async {
    final s = AppState.I;
    await s.loadDemo();
    final before = s.budget;
    expect(s.startCamp(), isNull);
    expect(s.budget, before - AppState.campPrices.first);
    expect(s.campActive, isTrue);
    expect(s.startCamp(), 'ON');
    s.currentRound++;
    expect(s.campActive, isFalse, reason: 'the camp is for one round');
  });
}
