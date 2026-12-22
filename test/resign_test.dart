import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egypt_engine/transfers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> ready() async {
    final s = AppState.I;
    await s.loadDemo();
    s.resigned = false;
    s.offers.clear();
    s.fillLineupByPosition();
    return s;
  }

  test('leaving the club leaves him with nothing to run', () async {
    final s = await ready();
    final me = s.club!;
    final rival = s.clubs.firstWhere((c) => c.id != me.id);
    s.offers.add(
      Offer(
        id: 'x',
        playerId: rival.players.first.id,
        fromClubId: me.id,
        toClubId: rival.id,
        amount: 1000000,
        proposedByClubId: me.id,
      ),
    );
    expect(s.hasClub, isTrue);
    expect(s.resign(), isNull);
    expect(s.resigned, isTrue);
    expect(s.hasClub, isFalse);
    expect(s.outgoingOffers, isEmpty);
    expect(s.startingXI, isEmpty);
    expect(s.sessions.every((x) => x == null), isTrue);
    expect(s.resignedClubTitle(true), me.ar);
  });

  test('the league is not reset when he walks out', () async {
    final s = await ready();
    final clubs = s.clubs.length;
    final rounds = s.schedule.length;
    expect(s.resign(), isNull);
    expect(s.clubs.length, clubs);
    expect(s.schedule.length, rounds);
    // and nothing plays for him any more
    s.seasonStart = DateTime.now().subtract(const Duration(days: 40));
    s.lastPlayedDay = null;
    expect(s.syncToNow(), 0);
  });

  test('resigning twice is refused, and no club is refused outright', () async {
    final s = await ready();
    expect(s.resign(), isNull);
    expect(s.resign(), 'ALREADY');
  });
}
