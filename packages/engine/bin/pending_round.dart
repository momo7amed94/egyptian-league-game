import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/cup_day.dart';
import 'package:egypt_engine/round.dart';
import 'package:egypt_engine/round_json.dart';
import 'package:egypt_engine/round_schedule.dart';
import 'package:egypt_engine/economy_day.dart';
import 'package:egypt_engine/missions.dart';
import 'package:egypt_engine/market_day.dart';

String requiredEnv(String name) {
  final v = Platform.environment[name];
  if (v == null || v.isEmpty) throw StateError('Missing $name');
  return v;
}

/// The bearer token the resolver writes with. A runner hands in a short-lived
/// OAuth token for the resolver service account; anything else falls back to
/// the email/password sign-in used for local runs.
Future<String> _accessToken(HttpClient http) async {
  final given = Platform.environment['GOOGLE_ACCESS_TOKEN']?.trim();
  if (given != null && given.isNotEmpty) return given;
  final botEmail = requiredEnv('BOT_EMAIL');
  final auth = await request(
    http,
    'POST',
    Uri.https(
      'identitytoolkit.googleapis.com',
      '/v1/accounts:signInWithPassword',
      {'key': requiredEnv('FIREBASE_API_KEY')},
    ),
    body: {
      'email': botEmail,
      'password': requiredEnv('BOT_PASSWORD'),
      'returnSecureToken': true,
    },
    label: 'Bot sign-in',
    describeFailure: (body) => describeAuthFailure(body, botEmail),
  );
  final token = auth?['idToken'];
  if (token is! String || token.isEmpty)
    throw StateError('Missing bot ID token');
  _lastAuth = auth;
  return token;
}

/// The legacy sign-in's answer, kept only for the uid the seed steps need.
Map<String, dynamic>? _lastAuth;

Future<void> main(List<String> args) async {
  if (args.length != 1 ||
      ![
        '--check',
        '--resolve',
        '--transfers',
        '--offers',
        '--economy',
        '--market',
        '--count',
        '--wipe',
        '--seed',
        '--clear-start',
        '--seed-clubs',
        '--seed-manager',
        '--refs',
      ].contains(args.single)) {
    stderr.writeln('Usage: pending_round --check | --resolve | --transfers | --offers');
    exitCode = 2;
    return;
  }
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final season = requiredEnv('SEASON_ID');
    final project = requiredEnv('FIREBASE_PROJECT_ID');
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(season) ||
        !RegExp(r'^[a-z0-9-]+$').hasMatch(project)) {
      throw StateError('Invalid project or season identifier');
    }
    // The server's own identity: a short-lived OAuth token from the runner's
    // workload identity (GOOGLE_ACCESS_TOKEN), so the resolver needs no
    // Firebase user account at all. A local run may still hand in the old
    // email/password bot sign-in.
    final token = await _accessToken(http);
    final db = 'projects/$project/databases/(default)/documents';
    final root = 'leagues/$season';
    Uri url(String path) => Uri.https('firestore.googleapis.com', '/v1/$path');
    Future<Map<String, dynamic>?> read(String path) => request(
      http,
      'GET',
      url('$db/$path'),
      token: token,
      missingOK: true,
      label: 'Read $path',
    );
    /// The season's start date. A trial run hands the date straight in, so a
    /// trial never has to write the shared season document the app owns.
    Future<DateTime?> seasonStart() async {
      final given = Platform.environment['SEASON_START'];
      if (given != null && given.isNotEmpty) {
        return DateTime.parse(given).toLocal();
      }
      final doc = await read('season/current');
      final raw = doc?['fields']?['start_date']?['timestampValue'];
      return raw is String ? DateTime.parse(raw).toLocal() : null;
    }

    /// A staged trial kick-off: how many minutes from now the round starts.
    /// Zero means the season's own schedule decides, as it does in play.
    final stageMinutes = int.tryParse(Platform.environment['STAGE_MINUTES'] ?? '');

    DateTime kickoffFor(DateTime start, int round) {
      final minutes = stageMinutes;
      if (minutes != null && minutes > 0) {
        return DateTime.now().add(Duration(minutes: minutes));
      }
      return kickoffOfRound(start, round);
    }

    /// The clock a trial run works by. Only a trial hands one in, so a trial
    /// can stand just after a kick-off the rules let it stage for tonight.
    DateTime nowLocal() {
      final given = Platform.environment['TRIAL_NOW'];
      if (given != null && given.isNotEmpty) return DateTime.parse(given).toLocal();
      return DateTime.now();
    }

    /// Who holds which club, read from the clubs the phones claimed. A club
    /// nobody claimed still plays: its own default eleven, run by the server.
    var managerUids = <int, String>{};

    /// One round, built from what the server already holds: its fixtures from
    /// the engine's own schedule and its elevens from what the managers saved.
    var buildWhy = '';

    /// The eleven a club takes into a round: the one it saved for this round,
    /// else the last one it saved, else a weak side made of its own squad. A
    /// round is played for every club; nobody sits it out.
    Future<Map<String, dynamic>?> _entryFor(
      int roundNo,
      int clubId,
      Map<int, List<Map<String, dynamic>>> squads,
    ) async {
      for (var r = roundNo; r >= 1; r--) {
        final doc = await read('$root/lineup_rounds/$r/clubs/$clubId');
        if (doc == null) continue;
        final raw = (doc['fields'] as Map)['lineup_json']?['stringValue'];
        if (raw is String) return jsonDecode(raw) as Map<String, dynamic>;
      }
      // قرار محمد (٢٢ ديسمبر ٢٠٢٦، ١١:٠٠): «التطبيق عمره ما يملّي تشكيلة،
      // والسيرفر كمان ما يملّيش وقت الجولة». وقراره ١١:٠٢: «الماتش بيتلعب زي
      // أي ماتش، بالفريق اللي موجود، والناقص بيضعّفه. مفيش تأجيل.»
      // يعني: مفيش ملء ومفيش صناعة تشكيلة — النادي بينزل باللي اتحفظ، ولو
      // مفيش حاجة اتحفظت بينزل فاضي وبيتضعّف، والجولة بتتحسب عادي.
      // Nobody saved an eleven for this club: it plays the squad the league
      // file already ships, best eleven first. A round is never lost because
      // no phone was open before kickoff (قرار ٢٤ ديسمبر ٢٠٢٦).
      final squad = squads[clubId] ?? const <Map<String, dynamic>>[];
      if (squad.isNotEmpty) {
        final ranked = [...squad]..sort((a, b) =>
            ((b['rating'] as num?) ?? 60).compareTo((a['rating'] as num?) ?? 60));
        final xi = ranked.take(11).toList();
        final avg = xi
                .map((p) => ((p['rating'] as num?) ?? 60).toDouble())
                .reduce((a, b) => a + b) /
            xi.length;
        return {
          'club_id': clubId,
          'name_ar': '',
          'name_en': '',
          'squad_rating': avg,
          'xi_rating': avg,
          'def_rating': avg,
          'mid_rating': avg,
          'att_rating': avg,
          'tactic': 'balanced',
          'press': 'mid',
          'style_bonus': 0,
          'tackling': 1,
          'human': managerUids.containsKey(clubId),
          'position_penalty': 0,
          'pitch_boost': 0,
          'squad': xi,
          'bench': const [],
        };
      }
      return {
        'club_id': clubId,
        'name_ar': '',
        'name_en': '',
        'squad_rating': 0,
        'xi_rating': 0,
        'tactic': 'balanced',
        'press': 'mid',
        'style_bonus': 0,
        'tackling': 1,
        'human': managerUids.containsKey(clubId),
        'position_penalty': 0,
        'pitch_boost': 0,
        'squad': const [],
        'bench': const [],
      };
    }

    Future<Map<String, dynamic>?> _buildFor(
      List<Fixture> schedule,
      int roundNo,
      DateTime start,
      DateTime now,
    ) async {
      final fixtures = schedule.where((f) => f.round == roundNo).toList();
      if (fixtures.isEmpty) {
        buildWhy = 'round $roundNo has no fixtures';
        return null;
      }
      // The squads come from the league file in the repository: the same data
      // every phone ships with, so the server needs nobody to be online.
      final squads = <int, List<Map<String, dynamic>>>{};
      for (final candidate in [
        '../../assets/data/league.json',
        'assets/data/league.json',
        '../assets/data/league.json',
      ]) {
        final file = File(candidate);
        if (!file.existsSync()) continue;
        final league = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        for (final club in (league['clubs'] as List)) {
          final c = club as Map<String, dynamic>;
          final id = (c['id'] as num).toInt();
          squads[id] = [
            for (final p in (c['players'] as List))
              {
                'id': '${(p as Map)['id']}',
                'name_ar': '${p['ar'] ?? ''}',
                'name_en': '${p['en'] ?? ''}',
                'group': '${p['grp'] ?? 'MID'}',
                'rating': (p['rating'] as num?)?.toInt() ?? 60,
              },
          ];
        }
        break;
      }
      final clubs = <Map<String, dynamic>>[];
      final played = <Fixture>[];
      for (final f in fixtures) {
        final home = await _entryFor(roundNo, f.homeId, squads);
        final away = await _entryFor(roundNo, f.awayId, squads);
        if (home == null || away == null) continue;
        played.add(f);
        clubs.add(home);
        clubs.add(away);
      }
      if (played.isEmpty) {
        buildWhy =
            'round $roundNo: ${squads.length} squads known, '
            '${fixtures.length} fixtures, none playable';
        return null;
      }
      final manifest = <String, dynamic>{
        'round': roundNo,
        'referee': refereeForRound(roundNo),
        'fixtures': [
          for (final f in played)
            {'round': f.round, 'home_id': f.homeId, 'away_id': f.awayId},
        ],
        'clubs': clubs,
      };
      return {
        'fields': {
          'round': {'integerValue': '$roundNo'},
          'round_id': {'stringValue': '$roundNo'},
          'kickoff_at': {
            'timestampValue':
                kickoffFor(start, roundNo).toUtc().toIso8601String(),
          },
          'staged_at': {'timestampValue': now.toUtc().toIso8601String()},
          'fixture_ids': {
            'arrayValue': {
              'values': [
                for (final f in played) {'stringValue': '${f.id}'},
              ],
            },
          },
          'input_json': {'stringValue': jsonEncode(manifest)},
          'manager_uid_by_club': {
            'mapValue': {
              'fields': {
                for (final e in managerUids.entries)
                  '${e.key}': {'stringValue': e.value},
              },
            },
          },
        },
      };
    }

    /// Builds the coming round from the season's own dates. Shaped like a
    /// staged round document so the rest of the resolver runs unchanged.
    Future<Map<String, dynamic>?> buildDueRound() async {
      final start = await seasonStart();
      if (start == null) {
        buildWhy = 'the season has no start date';
        return null;
      }
      // Every club in the league plays, claimed or not: the schedule comes
      // from the roster file the phones ship with, not from who signed up.
      final roster = <int>[];
      for (final candidate in [
        '../../assets/data/league.json',
        'assets/data/league.json',
        '../assets/data/league.json',
      ]) {
        final file = File(candidate);
        if (!file.existsSync()) continue;
        final league = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        for (final club in (league['clubs'] as List)) {
          roster.add(((club as Map)['id'] as num).toInt());
        }
        break;
      }
      final clubsDoc = await request(
        http,
        'GET',
        url('$db/clubs'),
        token: token,
        missingOK: true,
        label: 'Read clubs',
      );
      managerUids = <int, String>{};
      for (final doc in (clubsDoc?['documents'] as List? ?? const [])) {
        final fields = (doc['fields'] as Map?)?.cast<String, dynamic>();
        final id = int.tryParse((doc['name'] as String).split('/').last);
        final uid = fields?['uid']?['stringValue'];
        if (id != null && uid is String && uid.isNotEmpty) {
          managerUids[id] = uid;
        }
      }
      // The league also keeps its own manager links; a manager registered
      // there holds his club even before the claim is written elsewhere.
      final managerDocs = await request(
        http,
        'GET',
        url('$db/$root/managers'),
        token: token,
        missingOK: true,
        label: 'Read managers',
      );
      for (final doc in (managerDocs?['documents'] as List? ?? const [])) {
        final fields = (doc['fields'] as Map?)?.cast<String, dynamic>();
        final clubId = int.tryParse(
          '${fields?['club_id']?['integerValue'] ?? ''}',
        );
        final uid = (doc['name'] as String).split('/').last;
        if (clubId != null && uid.isNotEmpty && !managerUids.containsKey(clubId)) {
          managerUids[clubId] = uid;
        }
      }
      final ids = roster.isEmpty
          ? (managerUids.keys.toList()..sort())
          : (roster..sort());
      if (ids.length < 2) {
        buildWhy = 'only ${ids.length} clubs in the league';
        return null;
      }
      ids.sort();
      final schedule = generateSchedule(ids);
      final now = nowLocal();
      final rounds = schedule.isEmpty
          ? 0
          : schedule.map((f) => f.round).reduce((a, b) => a > b ? a : b);
      for (var r = 1; r <= rounds; r++) {
        if (await read('$root/resolved_rounds/$r') != null) continue;
        final built = await _buildFor(schedule, r, start, now);
        if (built == null) {
          buildWhy = 'round $r could not be built';
          return null;
        }
        // The rules only let the server write a round's results once the
        // round is staged and its kick-off has passed. So the server stages
        // the round itself, then plays it when the hour comes.
        await request(
          http,
          'POST',
          url('$db:commit'),
          token: token,
          body: {
            'writes': [
              {
                'update': {
                  'name': '$db/$root/resolver/current',
                  'fields': (built['fields'] as Map).cast<String, Object>(),
                },
              },
            ],
          },
          label: 'Stage round',
        );
        final kickoff = kickoffFor(start, r);
        if (now.isBefore(kickoff)) {
          buildWhy = 'round $r staged, kicks off at $kickoff';
          return null;
        }
        return built;
      }
      buildWhy = 'the season is played out';
      return null;
    }

    Future<List<Map<String, dynamic>>> queryWhere(
      String collection,
      String field,
      Map<String, Object> value,
    ) async {
      final res = await requestRaw(
        http,
        'POST',
        url('$db/$root:runQuery'),
        token: token,
        label: 'Query $collection',
        body: {
          'structuredQuery': {
            'from': [
              {'collectionId': collection},
            ],
            'where': {
              'fieldFilter': {
                'field': {'fieldPath': field},
                'op': 'EQUAL',
                'value': value,
              },
            },
          },
        },
      );
      if (res is! List) return const [];
      return [
        for (final row in res)
          if (row is Map && row['document'] is Map)
            (row['document'] as Map).cast<String, dynamic>(),
      ];
    }

    if (args.single == '--seed' || args.single == '--clear-start') {
      // A trial season needs a start date in the past; the real one starts
      // when the first manager takes a club.
      if (args.single == '--clear-start') {
        await request(
          http,
          'DELETE',
          url('$db/season/current'),
          token: token,
          missingOK: true,
          label: 'Clear season start',
        );
        return report(false, 'Season start cleared');
      }
      final days = int.tryParse(Platform.environment['SEED_DAYS'] ?? '4') ?? 4;
      final start = DateTime.now().toUtc().subtract(Duration(days: days));
      await request(
        http,
        'PATCH',
        url('$db/season/current?updateMask.fieldPaths=start_date'),
        token: token,
        body: {
          'fields': {
            'start_date': {'timestampValue': start.toIso8601String()},
          },
        },
        label: 'Seed season start',
      );
      return report(false, 'Season start set to $start');
    }

    if (args.single == '--refs') {
      // What the server actually holds right now, path by path.
      final out = <String>[];
      for (final path in ['clubs', 'players', 'season']) {
        final listed = await request(
          http,
          'GET',
          url('$db/$path'),
          token: token,
          missingOK: true,
          label: 'Read $path',
        );
        var docs = (listed?['documents'] as List? ?? const []);
        // The list comes a page at a time; walk it so the count is the whole
        // collection, not the first hundred.
        var page = listed?['nextPageToken'] as String?;
        while (page != null && page.isNotEmpty) {
          final more = await request(
            http,
            'GET',
            Uri.https('firestore.googleapis.com', '/v1/$db/$path', {
              'pageToken': page,
            }),
            token: token,
            missingOK: true,
            label: 'Read $path page',
          );
          docs = [
            ...docs,
            ...(more?['documents'] as List? ?? const []),
          ];
          page = more?['nextPageToken'] as String?;
        }
        out.add('$path: ${docs.length} documents'
            '${docs.isEmpty ? '' : ' (first: ${(docs.first['name'] as String).split('/').last})'}');
      }
      final seasonDoc = await read('season/current');
      out.add('season/current: ${seasonDoc == null ? 'none' : seasonDoc['fields']}');
      stdout.writeln(out.join('\n'));
      for (final path in ['leagues/trial-1/resolved_rounds', 'leagues/trial-1/clubs']) {
        try {
          final listed = await request(
            http,
            'GET',
            url('$db/$path'),
            token: token,
            missingOK: true,
            label: 'Read $path',
          );
          stdout.writeln(
            '$path: ${(listed?['documents'] as List? ?? const []).length} documents',
          );
        } on Object catch (e) {
          stdout.writeln('$path: unreadable ($e)');
        }
      }
      return report(false, 'Refs read');
    }

    if (args.single == '--seed-manager') {
      // One manager on a trial league, so the money and the missions have
      // somebody to belong to. The club is written on the trial path only.
      final uid = (Platform.environment['SEED_UID'] ??
              (_lastAuth?['localId'] as String? ?? ''))
          .trim();
      if (uid.isEmpty) throw StateError('Missing bot uid');
      final clubId = int.tryParse(Platform.environment['SEED_CLUB_ID'] ?? '7') ?? 7;
      final league = jsonDecode(
        File('../../assets/data/league.json').existsSync()
            ? File('../../assets/data/league.json').readAsStringSync()
            : File('assets/data/league.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final club = (league['clubs'] as List)
          .cast<Map>()
          .firstWhere((c) => (c['id'] as num).toInt() == clubId);
      final ids = [
        for (final p in (club['players'] as List)) '${(p as Map)['id']}',
      ];
      await request(
        http,
        'POST',
        url('$db:commit'),
        token: token,
        body: {
          'writes': [
            {
              'update': {
                'name': '$db/$root/managers/$uid',
                'fields': {
                  'club_id': {'integerValue': '$clubId'},
                },
              },
            },
            {
              'update': {
                'name': '$db/$root/clubs/$clubId',
                'fields': {
                  'budget': {'integerValue': '5000000'},
                  'savings': {'integerValue': '0'},
                  'player_ids': {
                    'arrayValue': {
                      'values': [
                        for (final id in ids) {'stringValue': id},
                      ],
                    },
                  },
                },
              },
            },
          ],
        },
        label: 'Seed manager',
      );
      return report(false, 'Manager $uid holds club $clubId with ${ids.length} players');
    }

    if (args.single == '--seed-clubs') {
      // A trial league needs the clubs claimed, exactly as the phones claim
      // them. Every club goes to the bot, so no manager has an eleven and the
      // round runs on the OSM rule: the club's own default eleven.
      final uid = (Platform.environment['SEED_UID'] ??
              (_lastAuth?['localId'] as String? ?? ''))
          .trim();
      if (uid.isEmpty) throw StateError('Missing bot uid');
      final league = jsonDecode(
        File('../../assets/data/league.json').existsSync()
            ? File('../../assets/data/league.json').readAsStringSync()
            : File('assets/data/league.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final now = DateTime.now().toUtc().toIso8601String();
      final writes = <Map<String, dynamic>>[];
      final only = (Platform.environment['SEED_CLUB_IDS'] ?? '')
          .split(',')
          .map((v) => int.tryParse(v.trim()))
          .whereType<int>()
          .toSet();
      for (final club in (league['clubs'] as List)) {
        final m = club as Map;
        final id = (m['id'] as num).toInt();
        if (only.isNotEmpty && !only.contains(id)) continue;
        writes.add({
          'update': {
            'name': '$db/clubs/$id',
            'fields': {
              'uid': {'stringValue': uid},
              'display_name': {'stringValue': '${m['ar']}'},
              'club_id': {'integerValue': '$id'},
              'taken_at': {'timestampValue': now},
            },
          },
        });
      }
      await request(
        http,
        'POST',
        url('$db:commit'),
        token: token,
        body: {'writes': writes},
        label: 'Seed clubs',
      );
      return report(false, 'Seeded ${writes.length} clubs');
    }

    if (args.single == '--count' || args.single == '--wipe') {
      // The launch wipe: every trace of the trial season, and nothing that is
      // part of the game itself. Reference clubs and players are never touched.
      final targets = <String>[
        'clubs',
        'season/current',
        'leagues/$season/clubs',
        'leagues/$season/managers',
        'leagues/$season/lineup_rounds',
        'leagues/$season/matches',
        'leagues/$season/resolved_rounds',
        'leagues/$season/listings',
        'leagues/$season/purchase_intents',
        'leagues/$season/offers',
        'leagues/$season/offer_answers',
        'leagues/$season/transfers',
        'leagues/$season/cup_settlements',
        'leagues/$season/resolver',
        'leagues/$season/rounds',
      ];
      final report_ = <String>[];
      for (final path in targets) {
        final listed = await request(
          http,
          'GET',
          url('$db/$path'),
          token: token,
          missingOK: true,
          label: 'List $path',
        );
        final docs = (listed?['documents'] as List? ?? const [])
            .map((d) => (d['name'] as String).split('/documents/').last)
            .toList();
        if (args.single == '--count') {
          report_.add('$path: ${docs.length}');
          continue;
        }
        var gone = 0;
        final refused = <String>[];
        for (final name in docs) {
          try {
            await request(
              http,
              'DELETE',
              url('$db/$name'),
              token: token,
              missingOK: true,
              label: 'Delete $name',
            );
            gone++;
          } on Object {
            // A path the rules close to deletion is listed, not fatal: the
            // wipe still clears everything else and says what it could not.
            refused.add(name.split('/').last);
          }
        }
        report_.add(
          '$path: ${docs.length} -> ${docs.length - gone} (deleted $gone'
          '${refused.isEmpty ? '' : ', refused ${refused.length}: ${refused.join(', ')}'})',
        );
      }
      stdout.writeln(report_.join('\n'));
      return report(false, args.single == '--count' ? 'Counted' : 'Wiped');
    }

    if (args.single == '--market') {
      // The foreign faces on the market, decided by the round the server just
      // played, so every phone shows the same men at the same prices.
      if (await seasonStart() == null) {
        return report(false, 'No season start date');
      }
      var played = 0;
      for (var r = 1; r <= 60; r++) {
        if (await read('$root/resolved_rounds/$r') != null) played = r;
      }
      if (played == 0) return report(false, 'No round played yet');
      if (played % 3 != 0) {
        return report(false, 'Round $played brings no new faces');
      }
      final league = jsonDecode(
        File('../../assets/data/league.json').existsSync()
            ? File('../../assets/data/league.json').readAsStringSync()
            : File('assets/data/league.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final squad = <({String group, int rating, int value})>[];
      for (final club in (league['clubs'] as List)) {
        for (final p in ((club as Map)['players'] as List)) {
          final m = p as Map;
          squad.add((
            group: '${m['grp'] ?? 'MID'}',
            rating: (m['rating'] as num?)?.toInt() ?? 60,
            value: (m['value'] as num?)?.toInt() ?? 0,
          ));
        }
      }
      // عدد اللاعبين القابعين على القائمة دلوقتي، ومنهم اللي اتباع في الجولة.
      final marketList = await request(
        http,
        'GET',
        url('$db/$root/market'),
        token: token,
        missingOK: true,
        label: 'Read the market list',
      );
      final listed =
          (marketList?['documents'] as List?)?.length ?? 0;
      final soldThisRound = (marketList?['soldThisRound'] as num?)?.toInt() ?? 0;
      final refresh = marketRoundRefresh(
        listed: listed,
        sold: soldThisRound,
      );
      final wave = marketWave(
        round: played,
        sequenceStart: played * refresh.total,
        count: refresh.total,
        squad: squad,
      );
      final writes = <Map<String, dynamic>>[];
      for (final p in wave) {
        writes.add({
          'update': {
            'name': '$db/$root/market/${p.id}',
            'fields': {
              for (final e in p.toJson().entries)
                e.key: e.value is int
                    ? {'integerValue': '${e.value}'}
                    : {'stringValue': '${e.value}'},
            },
          },
          'currentDocument': {'exists': false},
        });
      }
      if (writes.isEmpty) return report(false, 'Round $played brings no new faces');
      await request(
        http,
        'POST',
        url('$db:commit'),
        token: token,
        body: {'writes': writes},
        label: 'Publish market',
      );
      return report(false, 'Round $played: ${writes.length} new faces');
    }

    if (args.single == '--economy') {
      // Money for the round the server just played, worked out here so no two
      // phones can disagree about a club's balance.
      final start = await seasonStart();
      if (start == null) return report(false, 'No season start date');
      // The league's clubs come from the roster file, the same list the round
      // plays from, so a club that has no manager is still paid its money.
      final league = jsonDecode(
        File('../../assets/data/league.json').existsSync()
            ? File('../../assets/data/league.json').readAsStringSync()
            : File('assets/data/league.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final rosterSquads = <int, List<String>>{};
      final ids = <int>[];
      for (final club in (league['clubs'] as List)) {
        final m = club as Map;
        final id = (m['id'] as num).toInt();
        ids.add(id);
        rosterSquads[id] = [
          for (final p in (m['players'] as List)) '${(p as Map)['id']}',
        ];
      }
      if (ids.length < 2) return report(false, 'No clubs in the league');
      ids.sort();
      final schedule = generateSchedule(ids);
      // A trial league has no club documents yet; the workflow may ask for
      // them to be opened with the roster's squad and a starting budget.
      if (Platform.environment['CREATE_MISSING'] == '1') {
        for (final id in ids) {
          if (await read('$root/clubs/$id') != null) continue;
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {
              'writes': [
                {
                  'update': {
                    'name': '$db/$root/clubs/$id',
                    'fields': {
                      'budget': {'integerValue': '5000000'},
                      'savings': {'integerValue': '0'},
                      'player_ids': {
                        'arrayValue': {
                          'values': [
                            for (final p in rosterSquads[id] ?? const [])
                              {'stringValue': p},
                          ],
                        },
                      },
                    },
                  },
                },
              ],
            },
            label: 'Open club $id',
          );
        }
      }

      // The last round the server played.
      var played = 0;
      for (var r = 1; r <= 60; r++) {
        if (await read('$root/resolved_rounds/$r') != null) played = r;
      }
      if (played == 0) return report(false, 'No round played yet');

      final results = <MatchResult>[];
      for (final f in schedule.where((f) => f.round <= played)) {
        final doc = await read('$root/matches/${f.id}');
        if (doc == null) continue;
        results.add(readScore(f, doc['fields'] as Map));
      }
      final table = buildTable(ids, results);
      final place = <int, int>{
        for (var i = 0; i < table.length; i++) table[i].clubId: i + 1,
      };
      final roundFixtures = schedule.where((f) => f.round == played).toList();

      var paid = 0;
      for (final id in ids) {
        final doc = await read('$root/clubs/$id');
        if (doc == null) continue;
        final fields = doc['fields'] as Map? ?? const {};
        int intOf(String key, [int fallback = 0]) =>
            int.tryParse('${fields[key]?['integerValue']}') ?? fallback;
        final atHome = roundFixtures.any((f) => f.homeId == id);
        final day = economyForRound(
          EconomyDayInput(
            position: place[id] ?? ids.length,
            stadiumCapacity: intOf('stadium_capacity'),
            capacityBuildDays: intOf('capacity_build_days'),
            squadValue: intOf('squad_value'),
            savings: intOf('savings'),
            playedAtHome: atHome,
          ),
        );
        // Missions the round just completed pay their reward here, once.
        final claimed = <String>{
          for (final v in (fields['missions_claimed']?['arrayValue']?['values'] as List? ?? const []))
            '${v['stringValue']}',
        };
        final stats = seasonStats(
          clubId: id,
          results: results,
          rank: place[id] ?? ids.length,
          points: table.firstWhere((r) => r.clubId == id).points,
        );
        final done = buildMissionViews(stats, claimed);
        var reward = 0;
        for (final m in done) {
          if (m.done && !claimed.contains(m.def.id)) {
            reward += m.def.reward;
            claimed.add(m.def.id);
          }
        }
        final budget = intOf('budget') + day.net + reward;
        final savings = intOf('savings') + day.interest;
        await request(
          http,
          'POST',
          url('$db:commit'),
          token: token,
          body: {
            'writes': [
              {
                'update': {
                  'name': '$db/$root/clubs/$id',
                  'fields': {
                    'budget': {'integerValue': '$budget'},
                    'savings': {'integerValue': '$savings'},
                    'last_economy': {'stringValue': jsonEncode(day.toJson())},
                    'economy_round': {'integerValue': '$played'},
                    'missions_claimed': {
                      'arrayValue': {
                        'values': [
                          for (final id in claimed) {'stringValue': id},
                        ],
                      },
                    },
                  },
                },
                'updateMask': {
                  'fieldPaths': [
                    'budget',
                    'savings',
                    'last_economy',
                    'economy_round',
                    'missions_claimed',
                  ],
                },
                'currentDocument': {'exists': true},
              },
            ],
          },
          label: 'Pay club $id',
        );
        paid++;
      }
      return report(false, 'Round $played paid: $paid clubs');
    }

    if (args.single == '--transfers') {
      String text(Map fields, String name) =>
          fields[name]['stringValue'] as String;
      int number(Map fields, String name) =>
          int.parse(fields[name]['integerValue'] as String);
      List<String> ids(Map fields, String name) => [
        for (final v
            in ((fields[name]['arrayValue']?['values'] as List?) ?? const []))
          v['stringValue'] as String,
      ];
      Map<String, Object> str(String v) => {'stringValue': v};
      Map<String, Object> num(int v) => {'integerValue': '$v'};
      Map<String, Object> listOf(List<String> v) => {
        'arrayValue': {
          'values': [for (final x in v) str(x)],
        },
      };

      var settled = 0;
      var refused = 0;
      for (final intent in await queryWhere('purchase_intents', 'status', {
        'stringValue': 'open',
      })) {
        final fields = intent['fields'] as Map;
        final path = (intent['name'] as String).split('/documents/').last;
        final playerId = text(fields, 'player_id');
        final buyerClub = number(fields, 'buyer_club_id');
        final buyerUid = text(fields, 'buyer_uid');
        final price = number(fields, 'price');
        final manager = await read('$root/managers/$buyerUid');
        final listing = await read('$root/listings/$playerId');
        final buyer = await read('$root/clubs/$buyerClub');
        if (manager == null || listing == null || buyer == null) continue;
        final listingFields = listing['fields'] as Map;
        final sellerClub = number(listingFields, 'seller_club_id');
        final seller = await read('$root/clubs/$sellerClub');
        if (seller == null) continue;
        final buyerFields = buyer['fields'] as Map;
        final sellerFields = seller['fields'] as Map;
        final buyerIds = ids(buyerFields, 'player_ids');
        final sellerIds = ids(sellerFields, 'player_ids');
        final outcome = settleTransfer(
          listing: TransferListing(
            playerId: playerId,
            sellerClubId: sellerClub,
            askPrice: number(listingFields, 'ask_price'),
            listedRound: number(listingFields, 'listed_round'),
            sold: listingFields['sold']?['booleanValue'] == true,
          ),
          buyerClubId: buyerClub,
          buyerBudget: number(buyerFields, 'budget'),
          sellerBudget: number(sellerFields, 'budget'),
          buyerSquadSize: buyerIds.length,
          sellerSquadSize: sellerIds.length,
          sellerOwnsPlayer: sellerIds.contains(playerId),
          intentPrice: price,
        );
        final refusal = outcome.receipt == null
            ? {
                'update': {
                  'name': '$db/$path',
                  'fields': {
                    'status': str('refused'),
                    'reason': str(outcome.rejection.name),
                  },
                },
                'updateMask': {
                  'fieldPaths': ['status', 'reason'],
                },
                'currentDocument': {'exists': true},
              }
            : null;
        if (refusal != null) {
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {
              'writes': [refusal],
            },
            label: 'Refuse purchase',
          );
          refused++;
          continue;
        }
        final r = outcome.receipt!;
        if (manager['fields']['club_id']['integerValue'] != '$buyerClub') {
          refused++;
          continue;
        }
        final writes = <Map<String, dynamic>>[
          {
            'update': {
              'name': '$db/$root/transfers/$playerId',
              'fields': {
                'player_id': str(playerId),
                'buyer_club_id': num(r.buyerClubId),
                'seller_club_id': num(r.sellerClubId),
                'price': num(r.price),
                'agent_fee': num(r.agentFee),
                'seller_proceeds': num(r.sellerProceeds),
              },
            },
            'currentDocument': {'exists': false},
            'updateTransforms': [
              {'fieldPath': 'settled_at', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
          {
            'update': {
              'name': '$db/$root/listings/$playerId',
              'fields': {
                'sold': {'booleanValue': true},
              },
            },
            'updateMask': {
              'fieldPaths': ['sold'],
            },
            'currentDocument': {'exists': true},
          },
          {
            'update': {
              'name': '$db/$root/clubs/$buyerClub',
              'fields': {
                'budget': num(r.buyerBudgetAfter),
                'player_ids': listOf([...buyerIds, playerId]),
              },
            },
            'updateMask': {
              'fieldPaths': ['budget', 'player_ids'],
            },
            'currentDocument': {'exists': true},
          },
          {
            'update': {
              'name': '$db/$root/clubs/$sellerClub',
              'fields': {
                'budget': num(r.sellerBudgetAfter),
                'player_ids': listOf([...sellerIds]..remove(playerId)),
              },
            },
            'updateMask': {
              'fieldPaths': ['budget', 'player_ids'],
            },
            'currentDocument': {'exists': true},
          },
          {
            'update': {
              'name': '$db/$path',
              'fields': {'status': str('settled')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'currentDocument': {'exists': true},
          },
        ];
        try {
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {'writes': writes},
            label: 'Settle transfer',
          );
          settled++;
        } on HttpFailure catch (e) {
          if (e.code == 409 || e.code == 400) continue; // already settled
          rethrow;
        }
      }
      // A listing lives three rounds. After that he goes back to his club,
      // whether anyone asked for him or not.
      var expired = 0;
      final stagedRound = await read('$root/resolver/current');
      final now = stagedRound == null
          ? 1
          : int.parse(stagedRound['fields']['round']['integerValue'] as String);
      for (final row in await queryWhere('listings', 'sold', {
        'booleanValue': false,
      })) {
        final fields = row['fields'] as Map;
        final listed = int.parse(
          fields['listed_round']['integerValue'] as String,
        );
        if (now - listed < 3) continue;
        final path = (row['name'] as String).split('/documents/').last;
        await request(
          http,
          'POST',
          url('$db:commit'),
          token: token,
          body: {
            'writes': [
              {'delete': '$db/$path'},
            ],
          },
          label: 'Expire listing',
        );
        expired++;
      }
      return report(
        false,
        'Transfers: $settled settled, $refused refused, $expired expired',
      );
    }

    if (args.single == '--offers') {
      // Offers, OSM style: a number goes on another club's player, that club
      // says yes, no, or a new number, and the two sides keep answering until
      // one of them says yes. An open offer holds part of the buying club's
      // money; the moment it closes the money is free again. Nothing here has
      // a clock: an offer waits for the club or for its manager to pull it.
      String text(Map fields, String name) =>
          fields[name]?['stringValue'] as String? ?? '';
      int number(Map fields, String name) =>
          int.tryParse('${fields[name]?['integerValue'] ?? ''}') ?? 0;
      List<String> ids(Map fields, String name) => [
        for (final v
            in ((fields[name]?['arrayValue']?['values'] as List?) ?? const []))
          v['stringValue'] as String,
      ];
      Map<String, Object> str(String v) => {'stringValue': v};
      Map<String, Object> intOf(int v) => {'integerValue': '$v'};
      Map<String, Object> listOf(List<String> v) => {
        'arrayValue': {
          'values': [for (final x in v) str(x)],
        },
      };
      String lastId(String name) => name.split('/').last;

      Future<List<Map<String, dynamic>>> listAll(String path) async {
        final out = <Map<String, dynamic>>[];
        String? page;
        do {
          final res = await request(
            http,
            'GET',
            Uri.https(
              'firestore.googleapis.com',
              '/v1/$db/$path',
              page == null ? null : {'pageToken': page},
            ),
            token: token,
            missingOK: true,
            label: 'List $path',
          );
          out.addAll([
            for (final d in (res?['documents'] as List? ?? const []))
              (d as Map).cast<String, dynamic>(),
          ]);
          page = res?['nextPageToken'] as String?;
        } while (page != null && page.isNotEmpty);
        return out;
      }

      // What a club asks for a player it did not list comes from the player's
      // own value in the league data, the same number the market is built on.
      final valueOf = <String, int>{};
      final leagueFile = File('../../assets/data/league.json').existsSync()
          ? File('../../assets/data/league.json')
          : File('assets/data/league.json');
      if (leagueFile.existsSync()) {
        final league =
            jsonDecode(leagueFile.readAsStringSync()) as Map<String, dynamic>;
        for (final c in (league['clubs'] as List)) {
          for (final p in ((c as Map)['players'] as List)) {
            final m = p as Map;
            valueOf['${m['id']}'] = (m['value'] as num?)?.toInt() ?? 0;
          }
        }
      }

      final clubDocs = await listAll('$root/clubs');
      final clubFields = {
        for (final d in clubDocs) int.parse(lastId(d['name'] as String)): d['fields'] as Map,
      };
      final budgetNow = <int, int>{
        for (final e in clubFields.entries) e.key: number(e.value, 'budget'),
      };
      final squadNow = <int, List<String>>{
        for (final e in clubFields.entries)
          e.key: ids(e.value, 'player_ids'),
      };
      final managedClubs = <int>{
        for (final m in await listAll('$root/managers'))
          number(m['fields'] as Map, 'club_id'),
      };

      final stagedNow = await read('$root/resolver/current');
      final roundNow = stagedNow == null
          ? 0
          : int.tryParse(
                  '${stagedNow['fields']?['round']?['integerValue'] ?? ''}',
                ) ??
                0;

      Offer readOffer(Map doc) {
        final f = doc['fields'] as Map;
        return Offer(
          id: lastId(doc['name'] as String),
          playerId: text(f, 'player_id'),
          fromClubId: number(f, 'from_club_id'),
          toClubId: number(f, 'to_club_id'),
          amount: number(f, 'amount'),
          proposedByClubId: number(f, 'proposed_by_club_id'),
          status: OfferStatus.values.firstWhere(
            (s) => s.name == text(f, 'status'),
            orElse: () => OfferStatus.open,
          ),
          parentId: f['parent_id'] == null ? null : text(f, 'parent_id'),
          round: number(f, 'round'),
        );
      }

      final book = <String, Offer>{};
      for (final doc in await queryWhere('offers', 'status', {
        'stringValue': 'open',
      })) {
        final o = readOffer(doc);
        book[o.id] = o;
      }
      final answerDocs = await listAll('$root/offer_answers');

      var accepted = 0;
      var refused = 0;
      var countered = 0;
      var pulled = 0;
      var waiting = 0;

      for (final id in book.keys.toList()) {
        final offer = book[id]!;
        if (offer.status != OfferStatus.open) continue;
        final buyer = offer.fromClubId;
        final seller = offer.toClubId;
        if (!squadNow.containsKey(buyer) || !squadNow.containsKey(seller)) {
          continue;
        }
        final answerDoc = answerDocs.cast<Map<String, dynamic>?>().firstWhere(
          (d) => text((d!['fields'] as Map), 'offer_id') == id,
          orElse: () => null,
        );
        String decision = '';
        var answerer = 0;
        var counterAmount = 0;
        if (answerDoc != null) {
          final af = answerDoc['fields'] as Map;
          decision = text(af, 'decision');
          answerer = number(af, 'club_id');
          counterAmount = number(af, 'amount');
        } else if (offer.proposedByClubId == buyer &&
            !managedClubs.contains(seller)) {
          // No manager holds the selling club, so the club itself answers.
          final answer = aiAnswersOffer(
            amount: offer.amount,
            value: valueOf[offer.playerId] ?? 0,
          );
          if (answer == AiAnswer.none) continue;
          decision = answer == AiAnswer.accept ? 'accept' : 'reject';
          answerer = seller;
        }
        if (decision.isEmpty) {
          waiting++;
          continue;
        }
        final answerPath = answerDoc == null
            ? null
            : lastId(answerDoc['name'] as String);
        final writes = <Map<String, dynamic>>[];
        if (answerPath != null) {
          writes.add({'delete': '$db/$root/offer_answers/$answerPath'});
        }

        if (decision == 'withdraw') {
          // Only the club that put the number on the table can pull it back.
          if (answerer != offer.proposedByClubId) {
            await request(
              http,
              'POST',
              url('$db:commit'),
              token: token,
              body: {'writes': writes},
              label: 'Drop a withdraw that is not the proposer',
            );
            continue;
          }
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {
              'writes': [
                ...writes,
                {
                  'update': {
                    'name': '$db/$root/offers/$id',
                    'fields': {'status': str('withdrawn')},
                  },
                  'updateMask': {
                    'fieldPaths': ['status'],
                  },
                  'currentDocument': {'exists': true},
                },
              ],
            },
            label: 'Withdraw offer',
          );
          book[id] = offer.copyWith(status: OfferStatus.withdrawn);
          pulled++;
          continue;
        }

        final ownsPlayer = squadNow[seller]!.contains(offer.playerId);
        final check = canAnswerOffer(
          offer: offer,
          clubId: answerer,
          budget: budgetNow[answerer == buyer ? buyer : seller] ?? 0,
          offers: book.values,
          answererSquadSize: squadNow[answerer]!.length,
          sellerOwnsPlayer: ownsPlayer,
        );
        if (!check.ok) {
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {
              'writes': [
                ...writes,
                {
                  'update': {
                    'name': '$db/$root/offers/$id',
                    'fields': {
                      'status': str('rejected'),
                      'reason': str(check.rejection.name),
                    },
                  },
                  'updateMask': {
                    'fieldPaths': ['status', 'reason'],
                  },
                  'currentDocument': {'exists': true},
                },
              ],
            },
            label: 'Refuse offer answer',
          );
          book[id] = offer.copyWith(status: OfferStatus.rejected);
          refused++;
          continue;
        }

        if (decision == 'reject') {
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {
              'writes': [
                ...writes,
                {
                  'update': {
                    'name': '$db/$root/offers/$id',
                    'fields': {'status': str('rejected')},
                  },
                  'updateMask': {
                    'fieldPaths': ['status'],
                  },
                  'currentDocument': {'exists': true},
                },
              ],
            },
            label: 'Reject offer',
          );
          book[id] = offer.copyWith(status: OfferStatus.rejected);
          refused++;
          continue;
        }

        if (decision == 'counter') {
          if (counterAmount <= 0) {
            // A number that says nothing changes nothing: the offer stays
            // open and the answer is dropped.
            await request(
              http,
              'POST',
              url('$db:commit'),
              token: token,
              body: {'writes': writes},
              label: 'Drop an empty counter',
            );
            waiting++;
            continue;
          }
          final next = counterOffer(
            from: offer,
            clubId: answerer,
            amount: counterAmount,
            id: '${offer.id}c',
            round: roundNow,
          );
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {
              'writes': [
                ...writes,
                {
                  'update': {
                    'name': '$db/$root/offers/$id',
                    'fields': {'status': str('countered')},
                  },
                  'updateMask': {
                    'fieldPaths': ['status'],
                  },
                  'currentDocument': {'exists': true},
                },
                {
                  'update': {
                    'name': '$db/$root/offers/${next.id}',
                    'fields': {
                      'player_id': str(next.playerId),
                      'from_club_id': intOf(next.fromClubId),
                      'to_club_id': intOf(next.toClubId),
                      'amount': intOf(next.amount),
                      'proposed_by_club_id': intOf(next.proposedByClubId),
                      'parent_id': str(offer.id),
                      'round': intOf(roundNow),
                      'status': str('open'),
                    },
                  },
                  'currentDocument': {'exists': false},
                },
              ],
            },
            label: 'Counter offer',
          );
          book[id] = offer.copyWith(status: OfferStatus.countered);
          book[next.id] = next;
          countered++;
          continue;
        }

        // accept
        final outcome = settleOffer(
          offer: offer,
          buyerBudget: budgetNow[buyer] ?? 0,
          sellerBudget: budgetNow[seller] ?? 0,
          buyerSquadSize: squadNow[buyer]!.length,
          sellerSquadSize: squadNow[seller]!.length,
          sellerOwnsPlayer: ownsPlayer,
        );
        if (outcome.receipt == null) {
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {
              'writes': [
                ...writes,
                {
                  'update': {
                    'name': '$db/$root/offers/$id',
                    'fields': {
                      'status': str('rejected'),
                      'reason': str(outcome.rejection.name),
                    },
                  },
                  'updateMask': {
                    'fieldPaths': ['status', 'reason'],
                  },
                  'currentDocument': {'exists': true},
                },
              ],
            },
            label: 'Refuse offer',
          );
          book[id] = offer.copyWith(status: OfferStatus.rejected);
          refused++;
          continue;
        }
        final r = outcome.receipt!;
        // Every other number on the same man is dead the moment he moves.
        for (final other in book.values.toList()) {
          if (other.id == id) continue;
          if (other.playerId != offer.playerId) continue;
          if (other.status != OfferStatus.open) continue;
          book[other.id] = other.copyWith(status: OfferStatus.withdrawn);
          writes.add({
            'update': {
              'name': '$db/$root/offers/${other.id}',
              'fields': {'status': str('withdrawn')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'currentDocument': {'exists': true},
          });
        }
        final buyerIds = [...squadNow[buyer]!, offer.playerId];
        final sellerIds = [...squadNow[seller]!]..remove(offer.playerId);
        writes.addAll([
          {
            'update': {
              'name': '$db/$root/transfers/${r.playerId}',
              'fields': {
                'player_id': str(r.playerId),
                'buyer_club_id': intOf(r.buyerClubId),
                'seller_club_id': intOf(r.sellerClubId),
                'price': intOf(r.price),
                'agent_fee': intOf(r.agentFee),
                'seller_proceeds': intOf(r.sellerProceeds),
              },
            },
            'currentDocument': {'exists': false},
            'updateTransforms': [
              {'fieldPath': 'settled_at', 'setToServerValue': 'REQUEST_TIME'},
            ],
          },
          {
            'update': {
              'name': '$db/$root/offers/$id',
              'fields': {'status': str('accepted')},
            },
            'updateMask': {
              'fieldPaths': ['status'],
            },
            'currentDocument': {'exists': true},
          },
          {
            'update': {
              'name': '$db/$root/clubs/$buyer',
              'fields': {
                'budget': intOf(r.buyerBudgetAfter),
                'player_ids': listOf(buyerIds),
              },
            },
            'updateMask': {
              'fieldPaths': ['budget', 'player_ids'],
            },
            'currentDocument': {'exists': true},
          },
          {
            'update': {
              'name': '$db/$root/clubs/$seller',
              'fields': {
                'budget': intOf(r.sellerBudgetAfter),
                'player_ids': listOf(sellerIds),
              },
            },
            'updateMask': {
              'fieldPaths': ['budget', 'player_ids'],
            },
            'currentDocument': {'exists': true},
          },
        ]);
        try {
          await request(
            http,
            'POST',
            url('$db:commit'),
            token: token,
            body: {'writes': writes},
            label: 'Settle offer',
          );
          budgetNow[buyer] = r.buyerBudgetAfter;
          budgetNow[seller] = r.sellerBudgetAfter;
          squadNow[buyer] = buyerIds;
          squadNow[seller] = sellerIds;
          book[id] = offer.copyWith(status: OfferStatus.accepted);
          accepted++;
        } on HttpFailure catch (e) {
          if (e.code == 409 || e.code == 400) continue; // already settled
          rethrow;
        }
      }
      return report(
        false,
        'Offers: $accepted accepted, $refused refused, $countered countered, '
        '$pulled withdrawn, $waiting waiting',
      );
    }


    var staged = await read('$root/resolver/current');
    // A staged round that has already been played is stale: the server moves
    // on to the coming round instead of stopping on the old one.
    if (staged != null) {
      final playedRound =
          int.tryParse('${staged['fields']?['round']?['integerValue'] ?? ''}');
      if (playedRound != null &&
          await read('$root/resolved_rounds/$playedRound') != null) {
        staged = null;
      }
    }
    if (staged == null) {
      // Nobody staged the round from a phone. The server can build it itself:
      // the season's start date, the engine's own schedule and the elevens the
      // managers already saved are all it needs.
      staged = await buildDueRound();
      if (staged == null) return report(false, 'No round due: $buildWhy');
    }
    final fields = staged['fields'] as Map;
    final roundNo = int.parse(fields['round']['integerValue'] as String);
    final kickoff = DateTime.parse(
      fields['kickoff_at']['timestampValue'] as String,
    );
    if (nowLocal().isBefore(kickoff))
      return report(false, 'Round $roundNo not due');
    final marker = '$root/resolved_rounds/$roundNo';
    if (await read(marker) != null)
      return report(false, 'Round $roundNo already resolved');
    if (args.single == '--check') return report(true, 'Round $roundNo due');

    final manifest =
        jsonDecode(fields['input_json']['stringValue'] as String)
            as Map<String, dynamic>;
    final managers =
        (fields['manager_uid_by_club']?['mapValue']?['fields'] as Map?)?.map(
          (k, v) =>
              MapEntry(int.parse(k as String), v['stringValue'] as String),
        );
    final base = {
      for (final c in manifest['clubs'] as List) c['club_id'] as int: c,
    };
    if (managers != null &&
        base.values.any(
          (c) => c['human'] == true && !managers.containsKey(c['club_id']),
        )) {
      throw StateError(
        'Manifest includes a human club without a registered manager',
      );
    }
    for (final manager in (managers ?? const <int, String>{}).entries) {
      final id = manager.key;
      final saved = await read('$root/lineup_rounds/$roundNo/clubs/$id');
      // A manager who has not saved an eleven keeps the squad the staged
      // round carries for his club; the round still plays for everyone else.
      if (saved == null) continue;
      final f = saved['fields'] as Map;
      final uid = f['uid']['stringValue'];
      final submittedRound = int.parse(f['round']['integerValue'] as String);
      final submittedAt = DateTime.parse(
        f['saved_at']['timestampValue'] as String,
      );
      final entry =
          jsonDecode(f['lineup_json']['stringValue'] as String)
              as Map<String, dynamic>;
      if (uid != manager.value ||
          submittedRound != roundNo ||
          !submittedAt.isBefore(kickoff) ||
          entry['club_id'] != id ||
          entry['human'] != true) {
        throw StateError(
          'Managed club $id has an invalid lineup for this round',
        );
      }
      base[id] = entry;
    }
    manifest['clubs'] = base.values.toList();
    final cup = manifest['cup_decider'] as Map<String, dynamic>?;
    final stage = cup?['stage'] as int?;
    if (cup != null) {
      if (stage == null ||
          stage < 0 ||
          stage > cupAdvanceAwards.length ||
          roundNo != (stage == cupAdvanceAwards.length ? 43 : 36 + stage * 2)) {
        throw StateError('Cup decider does not match the calendar');
      }
      manifest['neutral'] = stage == cupAdvanceAwards.length;
    }
    final input = parseRoundInput(manifest);
    validateRound(input, roundNo);
    final results = simulateRound(input);
    if (results.length != input.fixtures.length)
      throw StateError('Incomplete simulation');
    final writes = <Map<String, dynamic>>[];
    void create(String path, Map<String, Object> fields) {
      writes.add({
        'update': {
          'name': '$db/$path',
          'fields': fields.map(
            (k, v) => MapEntry(
              k,
              v is int ? {'integerValue': '$v'} : {'stringValue': v as String},
            ),
          ),
        },
        'currentDocument': {'exists': false},
        'updateTransforms': [
          {'fieldPath': 'resolved_at', 'setToServerValue': 'REQUEST_TIME'},
        ],
      });
    }

    for (var i = 0; i < results.length; i++) {
      final r = results[i];
      final f = input.fixtures[i];
      create('$root/matches/${f.id}', {
        'round': roundNo,
        'home_id': f.homeId,
        'away_id': f.awayId,
        'home_goals': r.homeGoals,
        'away_goals': r.awayGoals,
        'report_json': jsonEncode(reportFor(r)),
      });
    }
    if (cup != null && stage != null) {
      final firstLegs = <int, MatchResult>{};
      if (stage < cupAdvanceAwards.length) {
        for (final f in input.fixtures) {
          final prior = Fixture(roundNo - 1, f.awayId, f.homeId);
          final record = await read('$root/matches/${prior.id}');
          if (record == null)
            throw StateError('Missing official cup first leg');
          firstLegs[f.homeId] = readScore(prior, record['fields'] as Map);
        }
      }
      final receipt = settleCupDay(
        stage: stage,
        seasonSeed: cup['season_seed'] as int,
        decider: input,
        results: results,
        firstLegsByDeciderHome: firstLegs,
        openingByes: (cup['opening_byes'] as List? ?? const []).cast<int>(),
        sponsorPerClub: (cup['sponsor_by_club'] as Map? ?? const {}).map(
          (k, v) => MapEntry(int.parse(k as String), v as int),
        ),
      );
      create('$root/cup_settlements/$roundNo', {
        'round': roundNo,
        'settlement_json': jsonEncode(receipt),
      });
    }
    create(marker, {'round': roundNo, 'fixture_count': results.length});
    try {
      await request(
        http,
        'POST',
        url('$db:commit'),
        token: token,
        body: {'writes': writes},
        label: 'Commit round',
      );
    } on HttpFailure catch (e) {
      if ((e.code == 409 || e.code == 400) && await read(marker) != null) {
        return report(false, 'Round $roundNo already resolved');
      }
      rethrow;
    }
    report(
      false,
      'Round $roundNo committed atomically: ${results.length} fixtures',
    );
  } on RoundRefused catch (e) {
    // The round is not playable as it stands: say what is missing and leave the
    // season where it is. No stack trace, no half-written round.
    stderr.writeln('Round refused: ${e.reason}');
    exitCode = 2;
  } catch (e) {
    // Log allowlisted diagnostics, never raw bodies, URLs or credentials.
    if (Platform.environment['DEBUG_TYPE'] == '1') {
      stderr.writeln(e);
    }
    stderr.writeln(
      e is HttpFailure || e is StateError
          ? e
          : 'Resolver failed (${e.runtimeType})',
    );
    exitCode = 1;
  } finally {
    http.close(force: true);
  }
}

void validateRound(RoundInput input, int expectedRound) {
  if (expectedRound < 1 ||
      input.round != expectedRound ||
      input.fixtures.isEmpty ||
      input.refereeStrictness < 0 ||
      input.refereeStrictness > 4) {
    throw StateError('Invalid round manifest');
  }
  final seen = <int>{};
  for (final f in input.fixtures) {
    if (f.round != expectedRound ||
        !seen.add(f.homeId) ||
        !seen.add(f.awayId)) {
      throw StateError('Invalid or duplicate fixture');
    }
    for (final id in [f.homeId, f.awayId]) {
      final c = input.clubs[id];
      if (c == null) {
        throw StateError('Fixture names a club with no entry: $id');
      }
      if (c.bench.length > 7 ||
          {...c.squad.map((p) => p.id), ...c.bench.map((p) => p.id)}.length !=
              c.squad.length + c.bench.length) {
        throw StateError('Club $id names the same player twice');
      }
      if (c.squad.length < 11) {
        // A club short of eleven plays anyway, weaker — محمد: «الناقص
        // بيضعّفه والجولة بتتحسب عادي». The log says who and how short.
        stderr.writeln(
          'Round $expectedRound: club $id takes the pitch with '
          '${c.squad.length} players',
        );
      }
    }
  }
}

/// A round the server will not play as it stands, with the reason in words.
class RoundRefused implements Exception {
  final String reason;
  const RoundRefused(this.reason);
  @override
  String toString() => reason;
}

MatchResult readScore(Fixture expected, Map fields) {
  int number(String name) => int.parse(fields[name]['integerValue'] as String);
  if (number('home_id') != expected.homeId ||
      number('away_id') != expected.awayId ||
      number('round') != expected.round ||
      number('home_goals') < 0 ||
      number('away_goals') < 0) {
    throw StateError('Official cup leg does not match the bracket');
  }
  return MatchResult(
    homeId: expected.homeId,
    awayId: expected.awayId,
    homeGoals: number('home_goals'),
    awayGoals: number('away_goals'),
    homePossession: 0,
    homeShots: 0,
    awayShots: 0,
    homeOnTarget: 0,
    awayOnTarget: 0,
    events: const [],
    motmAr: '',
    motmEn: '',
  );
}

Map<String, Object> reportFor(MatchResult r) => {
  'home_possession': r.homePossession,
  'shots': [r.homeShots, r.awayShots],
  'on_target': [r.homeOnTarget, r.awayOnTarget],
  'corners': [r.homeCorners, r.awayCorners],
  'zones': [r.homeZones, r.awayZones],
  'ratings': r.ratings,
  'motm_ar': r.motmAr,
  'motm_en': r.motmEn,
  'events': [
    for (final e in r.events)
      {
        'minute': e.minute,
        'type': e.type,
        'club_id': e.clubId,
        'ar': e.textAr,
        'en': e.textEn,
        'player_id': e.playerId,
      },
  ],
};

void report(bool pending, String message) {
  stdout.writeln(message);
  final gh = Platform.environment['GITHUB_OUTPUT'];
  if (gh != null && gh.isNotEmpty) {
    File(gh).writeAsStringSync('pending=$pending\n', mode: FileMode.append);
  }
}

const _identityDiagnosticCodes = <String>{
  'API_KEY_INVALID',
  'API_KEY_SERVICE_BLOCKED',
  'API_KEY_HTTP_REFERRER_BLOCKED',
  'API_KEY_IP_ADDRESS_BLOCKED',
  'APP_NOT_AUTHORIZED',
  'CONFIGURATION_NOT_FOUND',
  'EMAIL_NOT_FOUND',
  'FAILED_PRECONDITION',
  'INVALID_ARGUMENT',
  'INVALID_EMAIL',
  'INVALID_LOGIN_CREDENTIALS',
  'INVALID_PASSWORD',
  'INVALID_TENANT_ID',
  'MISSING_EMAIL',
  'MISSING_PASSWORD',
  'OPERATION_NOT_ALLOWED',
  'PASSWORD_LOGIN_DISABLED',
  'PERMISSION_DENIED',
  'PROJECT_NOT_FOUND',
  'QUOTA_EXCEEDED',
  'RESOURCE_EXHAUSTED',
  'SERVICE_DISABLED',
  'TENANT_ID_MISMATCH',
  'TOO_MANY_ATTEMPTS_TRY_LATER',
  'UNAUTHENTICATED',
  'USER_DISABLED',
  'USER_NOT_FOUND',
  'invalid',
  'invalidParameter',
  'keyInvalid',
  'forbidden',
};

/// Map only stable provider codes to logs. A provider message or detail can
/// echo input, contain private identifiers, or carry workflow command syntax.
String describeAuthFailure(String raw, String email) {
  final cleaned = email.trim();
  final plausible = RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(cleaned);
  final emailStatus = email != cleaned
      ? 'has surrounding whitespace'
      : (!plausible ? 'invalid format' : 'configured; format looks valid');
  final codes = <String>{};
  void take(Object? candidate) {
    if (candidate is! String) return;
    final prefix = candidate.split(':').first.trim();
    if (_identityDiagnosticCodes.contains(prefix)) codes.add(prefix);
  }

  var detailCount = 0;
  try {
    final parsed = jsonDecode(raw);
    final error = parsed is Map ? parsed['error'] : null;
    if (error is Map) {
      take(error['status']);
      take(error['message']);
      for (final field in ['errors', 'details']) {
        final details = error[field];
        if (details is! List) continue;
        detailCount += details.length;
        for (final detail in details) {
          if (detail is! Map) continue;
          take(detail['reason']);
          take(detail['message']);
        }
      }
    }
  } on FormatException {
    // Do not print an unrecognized body.
  }
  final diagnostic = codes.isEmpty
      ? 'unrecognized provider code'
      : codes.join(', ');
  return '$diagnostic; provider details: $detailCount; bot email: $emailStatus';
}

class HttpFailure implements Exception {
  final String operation;
  final int code;
  final String? diagnostic;
  HttpFailure(this.operation, this.code, [this.diagnostic]);
  @override
  String toString() =>
      '$operation failed (HTTP $code)'
      '${diagnostic == null ? '' : ': $diagnostic'}';
}

Future<Object?> requestRaw(
  HttpClient client,
  String method,
  Uri url, {
  Map<String, Object>? body,
  String? token,
  required String label,
}) async {
  final req = await client.openUrl(method, url);
  req.followRedirects = false;
  if (token != null) req.headers.set('authorization', 'Bearer $token');
  if (body != null) {
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(body));
  }
  try {
    final res = await req.close().timeout(const Duration(seconds: 25));
    final text = await res
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) throw HttpFailure(label, res.statusCode);
    return jsonDecode(text);
  } on TimeoutException {
    throw HttpFailure('$label timed out', -1);
  }
}

Future<Map<String, dynamic>?> request(
  HttpClient client,
  String method,
  Uri url, {
  Map<String, Object>? body,
  String? token,
  bool missingOK = false,
  required String label,
  String Function(String)? describeFailure,
}) async {
  final req = await client.openUrl(method, url);
  req.followRedirects = false;
  if (token != null) req.headers.set('authorization', 'Bearer $token');
  if (body != null) {
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(body));
  }
  final res = await req.close().timeout(const Duration(seconds: 25));
  final text = await res
      .transform(utf8.decoder)
      .join()
      .timeout(const Duration(seconds: 25));
  if (missingOK && res.statusCode == 404) return null;
  if (res.statusCode != 200) {
    throw HttpFailure(label, res.statusCode, describeFailure?.call(text));
  }
  return jsonDecode(text) as Map<String, dynamic>;
}
