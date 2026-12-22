import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('نقطة التطوير = +١٠ تقدّم، والسقف +٦ تقييم للاعب', () async {
    final s = AppState.I;
    await s.loadDemo();
    final p = s.club!.players.first;
    s.devPoints = 20;
    s.boosts.remove(p.id);
    // أول نقطة: +١٠ تقدّم = +١ تقييم
    expect(s.spendDevPoint(p), isTrue);
    expect(s.boosts[p.id], 1);
    // لحد السقف
    for (var i = 0; i < 10; i++) {
      s.spendDevPoint(p);
    }
    expect(s.boosts[p.id], AppState.devBoostCap);
    // فوق السقف مفيش زيادة
    expect(s.spendDevPoint(p), isFalse);
  });
}
