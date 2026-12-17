import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('six training slots, a player sits in one slot only', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.clearTrainingSlots();
    expect(s.trainingSlots.length, 6);
    expect(s.trainingSlotsEmpty, isTrue);

    final p = s.club!.players.first;
    s.addToTrainingSlot(2, p.id);
    expect(s.trainingSlots[2], contains(p.id));
    expect(s.trainingSlotsEmpty, isFalse);

    // the same player cannot be in two sessions at once
    s.addToTrainingSlot(3, p.id);
    expect(s.trainingSlots[3], isEmpty);

    s.removeFromTrainingSlot(2, p.id);
    expect(s.trainingSlotsEmpty, isTrue);
  });

  test('the empty-session notice is raised once a day', () {
    final a = GameNotices.emptyTraining('2026-12-17');
    final b = GameNotices.emptyTraining('2026-12-18');
    expect(a.key, isNot(b.key));
    expect(a.route, 'training');
    expect(a.bodyAr, contains('فاضية'));
  });
}
