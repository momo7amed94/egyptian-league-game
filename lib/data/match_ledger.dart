import 'dart:convert';
import 'package:egypt_engine/engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Score-only record retained for existing in-memory tests.
class MatchRecord {
  final int homeGoals;
  final int awayGoals;
  final String computedBy;
  final int computedAtMs;
  final int disputes;

  const MatchRecord({
    required this.homeGoals,
    required this.awayGoals,
    this.computedBy = '',
    this.computedAtMs = 0,
    this.disputes = 0,
  });

  bool sameScoreAs(MatchRecord other) =>
      homeGoals == other.homeGoals && awayGoals == other.awayGoals;

  String encode() =>
      '$homeGoals|$awayGoals|$computedBy|$computedAtMs|$disputes';

  static MatchRecord? decode(String? raw) {
    if (raw == null) return null;
    final p = raw.split('|');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final a = int.tryParse(p[1]);
    if (h == null || a == null) return null;
    return MatchRecord(
      homeGoals: h,
      awayGoals: a,
      computedBy: p.length > 2 ? p[2] : '',
      computedAtMs: p.length > 3 ? (int.tryParse(p[3]) ?? 0) : 0,
      disputes: p.length > 4 ? (int.tryParse(p[4]) ?? 0) : 0,
    );
  }
}

/// What the app needs from the league ledger: read the server's result.
///
/// The app never writes a result. The server simulates the round and stores
/// it; the phone reads it. The write methods below exist only for tests that
/// stand in for the server.
abstract class MatchLedger {
  Future<Map<String, MatchResult>?> readRound(
    String seasonId,
    int round,
    List<Fixture> fixtures,
  ) async => null;

  /// The result the server stored for this match, or null when it has not been
  /// written yet.
  Future<MatchRecord?> read(String seasonId, String matchId);

  /// Players the server has on the market right now, as listings the app can
  /// show. Null when the server could not be read.
  Future<List<({String playerId, int clubId, int price})>?> readListings(
    String seasonId,
  ) async => null;

  /// The club's balance and squad as the server holds them.
  Future<Map<String, dynamic>?> readClub(String seasonId, int clubId) async =>
      null;

  /// The server's award receipt for a deciding cup day, or null when that day
  /// has not been settled. The receipt is the only source of cup money.
  Future<Map<String, dynamic>?> readCupSettlement(
    String seasonId,
    int round,
  ) async => null;

  /// Stands in for the server writing a result. Never called by the app.
  Future<MatchRecord?> claim(String seasonId, String matchId, MatchRecord mine);
}

/// In-memory ledger: used by the tests, and as the fallback when there is no
/// account or no network, so a manager can still play his own round.
class MemoryLedger extends MatchLedger {
  final Map<String, MatchRecord> _store = {};
  final List<({String matchId, MatchRecord record, String by})> disputes = [];
  int claims = 0;

  String _key(String seasonId, String matchId) => '$seasonId/$matchId';

  @override
  Future<MatchRecord?> read(String seasonId, String matchId) async =>
      _store[_key(seasonId, matchId)];

  @override
  Future<MatchRecord?> claim(
    String seasonId,
    String matchId,
    MatchRecord mine,
  ) async {
    claims++;
    final key = _key(seasonId, matchId);
    return _store[key] ??= mine;
  }
}

/// Read-only league results from the game server.
class FirestoreLedger implements MatchLedger {
  final FirebaseFirestore _db;
  FirestoreLedger([FirebaseFirestore? db])
    : _db = db ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _match(
    String seasonId,
    String matchId,
  ) => _db
      .collection('leagues')
      .doc(seasonId)
      .collection('matches')
      .doc(matchId);

  @override
  Future<MatchRecord?> read(String seasonId, String matchId) async {
    try {
      final snap = await _match(seasonId, matchId).get();
      final d = snap.data();
      if (d == null) return null;
      return MatchRecord(
        homeGoals: (d['home_goals'] as num?)?.toInt() ?? 0,
        awayGoals: (d['away_goals'] as num?)?.toInt() ?? 0,
        computedBy: (d['computed_by'] as String?) ?? '',
        disputes: (d['disputes'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, MatchResult>?> readRound(
    String seasonId,
    int round,
    List<Fixture> fixtures,
  ) async {
    if (fixtures.isEmpty) return null;
    final league = _db.collection('leagues').doc(seasonId);
    const source = GetOptions(source: Source.server);
    final marker = await league
        .collection('resolved_rounds')
        .doc('$round')
        .get(source);
    if (marker.data()?['fixture_count'] != fixtures.length ||
        marker.data()?['round'] != round)
      return null;
    final matches = await Future.wait(
      fixtures.map((f) => _match(seasonId, f.id).get(source)),
    );
    final out = <String, MatchResult>{};
    for (var i = 0; i < fixtures.length; i++) {
      final data = matches[i].data();
      if (data == null) return null;
      final f = fixtures[i];
      out[f.id] = decodeServerMatch(f, data);
    }
    return out;
  }

  @override
  Future<List<({String playerId, int clubId, int price})>?> readListings(
    String seasonId,
  ) async {
    try {
      final snap = await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('listings')
          .where('sold', isEqualTo: false)
          .get(const GetOptions(source: Source.server));
      return [
        for (final d in snap.docs)
          (
            playerId: d.id,
            clubId: (d.data()['seller_club_id'] as num).toInt(),
            price: (d.data()['ask_price'] as num).toInt(),
          ),
      ];
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>?> readClub(String seasonId, int clubId) async {
    try {
      final snap = await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('clubs')
          .doc('$clubId')
          .get(const GetOptions(source: Source.server));
      return snap.data();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>?> readCupSettlement(
    String seasonId,
    int round,
  ) async {
    try {
      final snap = await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('cup_settlements')
          .doc('$round')
          .get(const GetOptions(source: Source.server));
      final raw = snap.data()?['settlement_json'];
      if (raw is! String) return null;
      final receipt = jsonDecode(raw) as Map<String, dynamic>;
      if (receipt['stage'] is! int) return null;
      return receipt;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<MatchRecord?> claim(
    String seasonId,
    String matchId,
    MatchRecord mine,
  ) async {
    return read(seasonId, matchId);
  }
}

MatchResult decodeServerMatch(Fixture f, Map<String, dynamic> d) {
  if (d['round'] != f.round ||
      d['home_id'] != f.homeId ||
      d['away_id'] != f.awayId ||
      (d['home_goals'] as int) < 0 ||
      (d['away_goals'] as int) < 0) {
    throw const FormatException('Result does not match fixture');
  }
  final r = jsonDecode(d['report_json'] as String) as Map<String, dynamic>;
  final zones = r['zones'] as List;
  final events = (r['events'] as List).cast<Map>();
  return MatchResult(
    homeId: f.homeId,
    awayId: f.awayId,
    homeGoals: d['home_goals'] as int,
    awayGoals: d['away_goals'] as int,
    homePossession: r['home_possession'] as int,
    homeShots: r['shots'][0] as int,
    awayShots: r['shots'][1] as int,
    homeOnTarget: r['on_target'][0] as int,
    awayOnTarget: r['on_target'][1] as int,
    homeCorners: r['corners'][0] as int,
    awayCorners: r['corners'][1] as int,
    homeZones: (zones[0] as List).cast<int>(),
    awayZones: (zones[1] as List).cast<int>(),
    ratings: (r['ratings'] as Map).map(
      (k, v) => MapEntry(k as String, (v as num).toDouble()),
    ),
    motmAr: r['motm_ar'] as String,
    motmEn: r['motm_en'] as String,
    events: [
      for (final e in events)
        MatchEvent(
          e['minute'] as int,
          e['type'] as String,
          e['club_id'] as int?,
          e['ar'] as String,
          e['en'] as String,
          playerId: e['player_id'] as String?,
        ),
    ],
  );
}
