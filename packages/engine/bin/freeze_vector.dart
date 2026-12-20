import 'dart:convert';
import 'dart:io';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/round.dart';
import 'package:egypt_engine/round_json.dart';

/// Rewrites the frozen round vector after an intentional engine change.
void main() {
  final input =
      jsonDecode(
            File(
              'packages/engine/test_vectors/round_6.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final input0 = Map<String, dynamic>.from(input);
  final results = simulateRound(parseRoundInput(input0));
  final out = {
    'round': input['round'],
    'count': results.length,
    'results': [
      for (final r in results)
        {
          'home_id': r.homeId,
          'away_id': r.awayId,
          'home_goals': r.homeGoals,
          'away_goals': r.awayGoals,
          'possession': r.homePossession,
          'shots': [r.homeShots, r.awayShots],
          'on_target': [r.homeOnTarget, r.awayOnTarget],
          'corners': [r.homeCorners, r.awayCorners],
          'fingerprint': resultFingerprint(r),
        },
    ],
  };
  File(
    'packages/engine/test_vectors/round_6.expected.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(out)}\n');
  stdout.writeln('frozen ${results.length} results');
}
