import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every game event carries a route the app can open', () {
    final notices = [
      GameNotices.sold('أحمد', 'Ahmed'),
      GameNotices.missingPlayers(2),
      GameNotices.emptyTraining(),
      GameNotices.kickoff('الزمالك', 'Zamalek'),
      GameNotices.legend('ريفالدو', 'Rivaldo', 92),
      GameNotices.stadium('2'),
      GameNotices.newManager('أحمد', 'الزمالك', 'Zamalek'),
    ];
    expect(notices.length, 7);
    for (final n in notices) {
      expect(n.route, isNotEmpty);
      expect(n.titleAr, isNotEmpty);
      expect(n.bodyAr, isNotEmpty);
    }
    // the new-manager notice never carries an email, only a name and a club
    final nm = GameNotices.newManager('أحمد', 'الزمالك', 'Zamalek');
    expect(nm.bodyAr.contains('@'), isFalse);
    expect(nm.route, 'league');
    // one policy: the same event never fires twice
    final keys = notices.map((n) => n.key).toSet();
    expect(keys.length, notices.length);
  });

  test('the same notice is only pushed once', () async {
    final s = Notifications.I;
    s.reset();
    final n = GameNotices.missingPlayers(3);
    await s.push(n);
    await s.push(n);
    expect(s.sent.where((k) => k == n.key).length, 1);
  });
}
