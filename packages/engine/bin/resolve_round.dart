// Resolves one league round on a server, with no Flutter and no phone.
//
//   dart run bin/resolve_round.dart --in round.json --out results.json
//
// The input file is the whole round: the fixtures and, for every club, the
// setup and squad its manager saved. The output is one result per fixture,
// plus a fingerprint per match so two runs can be compared.
//
import 'dart:convert';
import 'dart:io';

import 'package:egypt_engine/round.dart';
import 'package:egypt_engine/round_json.dart';

Future<void> main(List<String> args) async {
  final inPath = _arg(args, '--in');
  final outPath = _arg(args, '--out');
  if (inPath == null) {
    stderr.writeln('usage: resolve_round --in round.json [--out results.json]');
    exit(2);
  }
  final input =
      jsonDecode(File(inPath).readAsStringSync()) as Map<String, dynamic>;
  final round = parseRoundInput(input);
  final results = simulateRound(round);

  final payload = {
    'round': round.round,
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
  final text = const JsonEncoder.withIndent('  ').convert(payload);
  if (outPath != null) {
    File(outPath).writeAsStringSync('$text\n');
    stdout.writeln('wrote $outPath (${results.length} results)');
  } else {
    stdout.writeln(text);
  }
}

String? _arg(List<String> args, String name) {
  final i = args.indexOf(name);
  if (i < 0 || i + 1 >= args.length) return null;
  return args[i + 1];
}
