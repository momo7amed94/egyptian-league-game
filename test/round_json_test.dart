import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/round_json.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  test('the round the phone stages survives the trip to the server', () {
    final s = AppState.I;
    return s.loadDemo().then((_) {
      s.fillLineupByPosition();
      final ids = s.clubs.take(4).map((c) => c.id).toList();
      final fixtures = [
        Fixture(1, ids[0], ids[1]),
        Fixture(1, ids[2], ids[3]),
      ];
      final input = s.roundInputFor(fixtures, roundNo: 1);
      final wire = roundInputJson(input);
      final back = parseRoundInput(Map<String, dynamic>.from(wire));
      expect(back.round, 1);
      expect(back.fixtures.length, input.fixtures.length);
      expect(back.clubs.length, input.clubs.length);
      final first = input.clubs.keys.first;
      expect(back.clubs[first]!.squad.length, input.clubs[first]!.squad.length);
      expect(back.clubs[first]!.setup.xiRating, input.clubs[first]!.setup.xiRating);
    });
  });
}
