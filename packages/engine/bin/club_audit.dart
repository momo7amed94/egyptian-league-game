// A read-only audit of every club's squad: what the phones ship with, what the
// server actually holds, and exactly which players are missing on either side.
//
// Run from a runner that hands in GOOGLE_ACCESS_TOKEN (Workload Identity), or
// locally with the old bot sign-in. It never writes.
import 'dart:convert';
import 'dart:io';

String requiredEnv(String name) {
  final v = Platform.environment[name];
  if (v == null || v.isEmpty) throw StateError('Missing $name');
  return v;
}

Future<String> accessToken(HttpClient http) async {
  final given = Platform.environment['GOOGLE_ACCESS_TOKEN']?.trim();
  if (given != null && given.isNotEmpty) return given;
  final botEmail = requiredEnv('BOT_EMAIL');
  final req = await http.postUrl(Uri.https(
    'identitytoolkit.googleapis.com',
    '/v1/accounts:signInWithPassword',
    {'key': requiredEnv('FIREBASE_API_KEY')},
  ));
  req.headers.contentType = ContentType.json;
  req.write(jsonEncode({
    'email': botEmail,
    'password': requiredEnv('BOT_PASSWORD'),
    'returnSecureToken': true,
  }));
  final res = await req.close();
  final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map;
  final token = body['idToken'];
  if (token is! String || token.isEmpty) {
    throw StateError('Bot sign-in failed: ${body['error']}');
  }
  return token;
}

Future<Map<String, dynamic>> getJson(
    HttpClient http, Uri url, String token) async {
  final req = await http.getUrl(url);
  req.headers.set('authorization', 'Bearer $token');
  final res = await req.close();
  final text = await res.transform(utf8.decoder).join();
  if (res.statusCode != 200) {
    throw StateError('GET $url -> ${res.statusCode}: $text');
  }
  return jsonDecode(text) as Map<String, dynamic>;
}

/// Every document in a collection, following page tokens.
Future<List<Map<String, dynamic>>> allDocs(
    HttpClient http, String db, String token, String collection) async {
  final docs = <Map<String, dynamic>>[];
  String? page;
  do {
    final uri = Uri.https(
      'firestore.googleapis.com',
      '/v1/$db/$collection',
      {'pageSize': '300', if (page != null) 'pageToken': page},
    );
    final body = await getJson(http, uri, token);
    for (final d in (body['documents'] as List? ?? const [])) {
      docs.add(d as Map<String, dynamic>);
    }
    page = body['nextPageToken'] as String?;
  } while (page != null && page.isNotEmpty);
  return docs;
}

String textOf(Map f, String key) =>
    (f[key] as Map?)?['stringValue'] as String? ?? '';

Future<void> main(List<String> args) async {
  final project = requiredEnv('FIREBASE_PROJECT_ID');
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  final token = await accessToken(http);
  final db = 'projects/$project/databases/(default)/documents';

  final rosterFile = [
    'assets/data/league.json',
    '../../assets/data/league.json',
    '../assets/data/league.json',
  ].map((p) => File(p)).firstWhere((f) => f.existsSync());
  final roster =
      jsonDecode(rosterFile.readAsStringSync()) as Map<String, dynamic>;
  final rosterClubs = <int, List<String>>{};
  final rosterPlayerNames = <int, Map<String, String>>{};
  final rosterNames = <int, String>{};
  for (final c in (roster['clubs'] as List)) {
    final m = c as Map<String, dynamic>;
    final id = (m['id'] as num).toInt();
    rosterNames[id] = (m['ar'] ?? m['en'] ?? '$id').toString();
    rosterClubs[id] = [
      for (final p in (m['players'] as List)) (p as Map)['id'].toString(),
    ];
    rosterPlayerNames[id] = {
      for (final p in (m['players'] as List))
        (p as Map)['id'].toString(): ((p)['ar'] ?? p['en'] ?? '').toString(),
    };
  }

  final server = await allDocs(http, db, token, 'players');
  final serverByClub = <int, List<String>>{};
  final serverByClubName = <int, List<String>>{};
  final serverName = <String, String>{};
  for (final d in server) {
    final f = (d['fields'] as Map).cast<String, dynamic>();
    final clubId = (f['club_id'] as Map?)?['integerValue'];
    final id = textOf(f, 'player_id');
    if (clubId == null || id.isEmpty) continue;
    serverByClub.putIfAbsent(int.parse('$clubId'), () => []).add(id);
    final nm = textOf(f, 'name_ar').isEmpty
        ? textOf(f, 'name_en')
        : textOf(f, 'name_ar');
    serverByClubName
        .putIfAbsent(int.parse('$clubId'), () => [])
        .add(nm.trim());
    serverName[id] = textOf(f, 'name_ar').isEmpty
        ? textOf(f, 'name_en')
        : textOf(f, 'name_ar');
  }

  final ids = <int>{...rosterClubs.keys, ...serverByClub.keys}.toList()..sort();
  var missingTotal = 0;
  var extraTotal = 0;
  stdout.writeln('club|name|roster|server|missing|extra|missing_names');
  for (final id in ids) {
    final rosterIds = rosterClubs[id] ?? const <String>[];
    final serverIds = serverByClub[id] ?? const <String>[];
    // Names are the thing a manager recognises; ids differ between the roster
    // file and the server, so the comparison is by name.
    final rosterNamesHere = rosterPlayerNames[id] ?? const <String, String>{};
    final serverNamesHere = (serverByClubName[id] ?? const <String>[])
        .map((n) => n.trim())
        .toSet();
    final missing = rosterNamesHere.entries
        .where((e) => !serverNamesHere.contains(e.value.trim()))
        .map((e) => e.key)
        .toList();
    final extra = (serverByClubName[id] ?? const <String>[])
        .where((n) => !rosterNamesHere.values.map((v) => v.trim()).contains(n.trim()))
        .toList();
    missingTotal += missing.length;
    extraTotal += extra.length;
    final names = missing.map((p) => serverName[p] ?? p).join(' / ');
    stdout.writeln('$id|${rosterNames[id] ?? id}|${rosterIds.length}|'
        '${serverIds.length}|${missing.length}|${extra.length}|$names');
  }
  stdout.writeln('TOTAL|clubs=${ids.length}|roster=${rosterClubs.values.fold(0, (a, b) => a + b.length)}'
      '|server=${server.length}|missing=$missingTotal|extra=$extraTotal');
}
