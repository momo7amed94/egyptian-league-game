import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/round.dart';
import 'package:egypt_engine/round_json.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the phone sends the three line ratings the server plays with', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    final me = s.club!;
    final setup = s.setupFor(me, human: true);
    final entry = ClubRoundInput(
      clubId: me.id,
      setup: setup,
      squad: s.picksFor(me, human: true),
      bench: s.benchFor(me, human: true),
      pitchBoost: s.pitchHomeBoost,
    );
    final json = clubRoundJson(entry);
    expect(json['def_rating'], setup.defRating);
    expect(json['mid_rating'], setup.midRating);
    expect(json['att_rating'], setup.attRating);

    // And they survive the trip back in.
    final back = parseRoundInput({
      'round': 1,
      'neutral': false,
      'referee': 1,
      'fixtures': [
        {'round': 1, 'home_id': me.id, 'away_id': me.id},
      ],
      'clubs': [json],
    });
    final read = back.clubs[me.id]!.setup;
    expect(read.defRating, setup.defRating);
    expect(read.midRating, setup.midRating);
    expect(read.attRating, setup.attRating);
  });

  test('another club plays its own shape, not the manager\'s', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    final other = s.clubs.firstWhere((c) => c.id != s.club!.id);

    s.setFormation('4-3-3');
    final a = s.lineStrengthsFor(other, human: false);
    s.setFormation('3-5-2');
    final b = s.lineStrengthsFor(other, human: false);
    expect(a.def, b.def);
    expect(a.mid, b.mid);
    expect(a.att, b.att);

    // My own club does follow the shape I pick.
    final mineA = s.lineStrengthsFor(s.club!, human: true);
    s.setFormation('4-3-3');
    final mineB = s.lineStrengthsFor(s.club!, human: true);
    expect(mineA.def == mineB.def && mineA.mid == mineB.mid,
        isFalse);
  });
}
