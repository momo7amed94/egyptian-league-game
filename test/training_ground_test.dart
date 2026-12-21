import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/economy.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the training ground follows the published curve', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.trainingLevel = 0;
    expect(s.trainingQuality, 1.0);
    s.trainingLevel = 1;
    expect(s.trainingQuality, closeTo(1.10, 0.0001));
    s.trainingLevel = 2;
    expect(s.trainingQuality, closeTo(1.25, 0.0001));
    s.trainingLevel = 3;
    expect(s.trainingQuality, closeTo(1.50, 0.0001));
    expect(Economy.trainingGroundBonus.length, 4);
  });
}
