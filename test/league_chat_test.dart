import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/league_chat.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a message is refused before it is written, not cut afterwards', () {
    expect(chatRefusal(''), 'EMPTY');
    expect(chatRefusal('   '), 'EMPTY');
    expect(chatRefusal('ا' * (chatMaxLength + 1)), 'LONG');
    expect(chatRefusal('ا' * chatMaxLength), isNull);
    expect(chatRefusal('أهلاً'), isNull);
  });

  test('a stored line keeps the man, the club and the words', () {
    final msg = LeagueMessage.fromJson('m1', {
      'club_id': 7,
      'manager_ar': 'محمد',
      'manager_en': 'Mohamed',
      'text': 'حد عنده مهاجم؟',
      'at': 1700000000000,
    });
    expect(msg, isNotNull);
    expect(msg!.clubId, 7);
    expect(msg.managerAr, 'محمد');
    expect(msg.text, 'حد عنده مهاجم؟');
    expect(msg.at.millisecondsSinceEpoch, 1700000000000);
  });

  test('an empty stored line is dropped, not shown as a blank row', () {
    expect(LeagueMessage.fromJson('m2', {'text': '   '}), isNull);
  });

  test('the room starts empty and nothing is invented to fill it', () async {
    final s = AppState.I;
    await s.loadDemo();
    // the demo has no server: no chat, and saying something says so
    expect(s.leagueChat, isEmpty);
    expect(await s.sendLeagueMessage('أهلاً'), 'OFFLINE');
    expect(await s.sendLeagueMessage(''), 'EMPTY');
    expect(s.leagueChat, isEmpty);
  });
}
