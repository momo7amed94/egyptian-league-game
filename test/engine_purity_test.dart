import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/round.dart';

List<PlayerPick> squad(String prefix, int base) => [
      for (var i = 0; i < 11; i++)
        PlayerPick('$prefix$i', '$prefix $i', '$prefix p$i',
            i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')), base + i % 6),
    ];

TeamSetup setup(int id, double rating) => TeamSetup(
      clubId: id,
      nameAr: 'نادي $id',
      nameEn: 'Club $id',
      squadRating: rating,
      xiRating: rating,
      human: true,
    );

void main() {
  test('the engine imports nothing but dart:math: no UI, no device, no clock',
      () {
    final dir = Directory('packages/engine/lib');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    for (final f in files) {
      final src = f.readAsStringSync();
      final imports = RegExp(r"^\s*import\s+'([^']+)'", multiLine: true)
          .allMatches(src)
          .map((m) => m.group(1)!)
          .toList();
      for (final i in imports) {
        expect(
            const {'dart:math', 'engine.dart', 'round.dart', 'cup_draw.dart', 'cup_settlement.dart', 'economy.dart'}.contains(i),
            isTrue,
            reason: '${f.path} imports $i; the engine must stay a pure library');
      }
      expect(src.contains('DateTime.now'), isFalse,
          reason: '${f.path} reads the clock; the caller must pass time in');
      expect(src.contains('Random()'), isFalse,
          reason: '${f.path} draws from an unseeded random');
      expect(src.contains('package:flutter'), isFalse);
      expect(src.contains('cloud_firestore'), isFalse);
    }
  });

  test('one round of the whole league: same inputs, same results, every time',
      () {
    final ids = [for (var i = 1; i <= 21; i++) i];
    final fixtures = <Fixture>[];
    for (var i = 0; i < ids.length - 1; i += 2) {
      fixtures.add(Fixture(5, ids[i], ids[i + 1]));
    }
    RoundInput input() => RoundInput(
          round: 5,
          fixtures: fixtures,
          refereeStrictness: 2,
          clubs: {
            for (final id in ids)
              id: ClubRoundInput(
                clubId: id,
                setup: setup(id, 60 + (id % 12).toDouble()),
                squad: squad('c$id', 60 + id % 12),
                pitchBoost: 0.02,
              ),
          },
        );

    final a = simulateRound(input());
    final b = simulateRound(input());
    expect(a.length, fixtures.length);
    expect(a.map(resultFingerprint).toList(),
        b.map(resultFingerprint).toList(),
        reason: 'a server and a replay must agree');
    for (final r in a) {
      expect(r.ratings.length, 22);
    }
  });

  test('a fixture whose club has no saved setup is skipped, not guessed', () {
    final out = simulateRound(RoundInput(
      round: 1,
      fixtures: const [Fixture(1, 1, 2), Fixture(1, 3, 4)],
      clubs: {
        1: ClubRoundInput(clubId: 1, setup: setup(1, 70), squad: squad('a', 70)),
        2: ClubRoundInput(clubId: 2, setup: setup(2, 70), squad: squad('b', 70)),
      },
    ));
    expect(out.length, 1);
    expect(out.first.homeId, 1);
  });

  test('the CLI and the app compute the same result: frozen test vector', () {
    final input = File('packages/engine/test_vectors/round_6.json')
        .readAsStringSync();
    final expected = File('packages/engine/test_vectors/round_6.expected.json')
        .readAsStringSync();
    final inputJson = jsonDecode(input) as Map<String, dynamic>;
    final expectedJson = jsonDecode(expected) as Map<String, dynamic>;
    final clubs = <int, ClubRoundInput>{};
    for (final c in inputJson['clubs'] as List) {
      final m = c as Map<String, dynamic>;
      final id = m['club_id'] as int;
      clubs[id] = ClubRoundInput(
        clubId: id,
        setup: TeamSetup(
          clubId: id,
          nameAr: m['name_ar'] as String,
          nameEn: m['name_en'] as String,
          squadRating: (m['squad_rating'] as num).toDouble(),
          xiRating: (m['xi_rating'] as num).toDouble(),
          tactic: m['tactic'] as String,
          press: m['press'] as String,
          styleBonus: (m['style_bonus'] as num).toDouble(),
          tackling: (m['tackling'] as num).toInt(),
          human: m['human'] as bool,
          positionPenalty: (m['position_penalty'] as num).toDouble(),
        ),
        squad: [
          for (final p in m['squad'] as List)
            PlayerPick((p as Map)['id'] as String, p['name_ar'] as String,
                p['name_en'] as String, p['group'] as String,
                (p['rating'] as num).toInt()),
        ],
        bench: [
          for (final p in ((m['bench'] as List?) ?? const []))
            PlayerPick((p as Map)['id'] as String, p['name_ar'] as String,
                p['name_en'] as String, p['group'] as String,
                (p['rating'] as num).toInt()),
        ],
        pitchBoost: (m['pitch_boost'] as num).toDouble(),
      );
    }
    final results = simulateRound(RoundInput(
      round: inputJson['round'] as int,
      refereeStrictness: inputJson['referee'] as int,
      fixtures: [
        for (final f in inputJson['fixtures'] as List)
          Fixture((f as Map)['round'] as int, f['home_id'] as int,
              f['away_id'] as int),
      ],
      clubs: clubs,
    ));
    final want = (expectedJson['results'] as List).first as Map;
    expect(resultFingerprint(results.first), want['fingerprint']);
  });
}
