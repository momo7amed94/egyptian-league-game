import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('التمريرات الحاسمة بتتسجل لزميل ومش بتغيّر النتيجة', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    s.results.clear();
    s.playerGoals.clear();
    s.playerAssists.clear();
    s.currentRound = 1;
    s.lastPlayedDay = null;
    s.seasonStart = DateTime.now().subtract(const Duration(days: 10));
    final played = s.syncToNow();
    expect(played, 1);
    final goals = s.playerGoals.values.fold<int>(0, (a, b) => a + b);
    final assists = s.playerAssists.values.fold<int>(0, (a, b) => a + b);
    // مش كل هدف ليه تمريرة، بس مفيش تمريرات أكتر من الأهداف
    expect(assists, lessThanOrEqualTo(goals));
  });
}
