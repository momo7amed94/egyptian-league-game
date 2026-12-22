import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> ready() async {
    final s = AppState.I;
    await s.loadDemo();
    s.managerName = null;
    s.clubNicknameAr = null;
    s.clubNicknameEn = null;
    s.clubEvents.clear();
    return s;
  }

  test('before any rename the screens show the real club and the plain word',
      () async {
    final s = await ready();
    expect(s.clubTitle(true), s.club!.ar);
    expect(s.clubTitle(false), s.club!.en);
    expect(s.managerTitle(true), 'المدير');
    expect(s.managerTitle(false), 'Manager');
  });

  test('a new club name is shown, and the real club is not touched', () async {
    final s = await ready();
    final realAr = s.club!.ar;
    final realEn = s.club!.en;
    expect(s.renameClub('نسور المدينة', english: 'City Eagles'), isNull);
    expect(s.clubTitle(true), 'نسور المدينة');
    expect(s.clubTitle(false), 'City Eagles');
    // the league, the table and the results still know the real club
    expect(s.clubRealTitle(true), realAr);
    expect(s.clubRealTitle(false), realEn);
    expect(s.club!.ar, realAr);
    expect(s.club!.en, realEn);
    expect(s.clubEvents.any((e) => e.kind == 'board'), isTrue);
  });

  test('a manager name replaces the plain word', () async {
    final s = await ready();
    expect(s.renameManager('محمد حسن'), isNull);
    expect(s.managerTitle(true), 'محمد حسن');
    expect(s.managerTitle(false), 'محمد حسن');
  });

  test('an empty name and an overlong one are refused, not cut', () async {
    final s = await ready();
    final before = s.clubTitle(true);
    expect(s.renameClub('   '), 'EMPTY');
    expect(s.clubTitle(true), before);
    expect(s.renameClub('ا' * (AppState.nameMaxLength + 1)), 'LONG');
    expect(s.clubTitle(true), before);
    expect(s.renameManager(''), 'EMPTY');
    expect(s.renameManager('م' * (AppState.nameMaxLength + 1)), 'LONG');
    expect(s.managerTitle(true), 'المدير');
    // exactly at the limit is fine
    expect(s.renameClub('ا' * AppState.nameMaxLength), isNull);
  });
}
