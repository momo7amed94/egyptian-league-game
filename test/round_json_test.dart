import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/round_json.dart';

void main() {
  test('the round the phone stages survives the trip to the server', () {
    final raw =
        jsonDecode(
              File('packages/engine/test_vectors/round_6.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final input = parseRoundInput(raw);
    final wire = roundInputJson(input);
    final back = parseRoundInput(jsonDecode(jsonEncode(wire)) as Map<String, dynamic>);
    expect(back.round, input.round);
    expect(back.refereeStrictness, input.refereeStrictness);
    expect(back.fixtures.length, input.fixtures.length);
    expect(back.clubs.length, input.clubs.length);
    final first = input.clubs.keys.first;
    expect(back.clubs[first]!.squad.length, input.clubs[first]!.squad.length);
    expect(back.clubs[first]!.setup.xiRating, input.clubs[first]!.setup.xiRating);
    expect(back.fixtures.first.homeId, input.fixtures.first.homeId);
  });
}
