import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'models.dart';

/// Server is the source of truth. The Firestore implementation is primary;
/// the bundled asset is only a bootstrap cache for the very first paint and a
/// fallback when the network or rules block the read.
abstract class LeagueRepository {
  Future<LeagueData> load();
}

class FirestoreLeagueRepository implements LeagueRepository {
  @override
  Future<LeagueData> load() async {
    final fs = FirebaseFirestore.instance;
    final clubsSnap =
        await fs.collection('clubs').get().timeout(const Duration(seconds: 25));
    final playersSnap = await fs
        .collection('players')
        .get(const GetOptions(source: Source.serverAndCache))
        .timeout(const Duration(seconds: 60));

    final byClub = <int, List<Player>>{};
    for (final d in playersSnap.docs) {
      final j = d.data();
      final cid = (j['club_id'] as num?)?.toInt();
      if (cid == null) continue;
      byClub.putIfAbsent(cid, () => <Player>[]).add(_player(j, d.id));
    }

    final clubs = <Club>[];
    for (final d in clubsSnap.docs) {
      final j = d.data();
      final cid = (j['club_id'] as num?)?.toInt() ??
          int.tryParse(d.id) ??
          (d.id.hashCode & 0x7fffffff);
      final players = byClub[cid] ?? <Player>[];
      players.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      final rs = players.map((p) => p.rating).whereType<int>().toList();
      clubs.add(Club(
        id: cid,
        ar: (j['name_ar'] ?? j['name_en'] ?? '') as String,
        en: (j['name_en'] ?? j['name_ar'] ?? '') as String,
        logoUrl: j['logo_url'] as String?,
        rating: rs.isEmpty ? null : (rs.reduce((a, b) => a + b) / rs.length),
        players: players,
      ));
    }
    clubs.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    return LeagueData(season: '2026/2027', clubs: clubs);
  }

  Player _player(Map<String, dynamic> j, String docId) {
    final grpRaw = (j['position_group'] ?? '') as String;
    String grp;
    switch (grpRaw) {
      case 'GK':
        grp = 'GK';
        break;
      case 'DF':
      case 'DEF':
        grp = 'DEF';
        break;
      case 'MF':
      case 'MID':
        grp = 'MID';
        break;
      default:
        grp = 'FWD';
    }
    final season = (j['season_2026_27'] as Map<String, dynamic>?) ?? const {};
    return Player(
      id: (j['player_id'] ?? docId) as String,
      ar: (j['name_ar'] ?? j['name_en'] ?? '') as String,
      en: (j['name_en'] ?? j['name_ar'] ?? '') as String,
      posAr: (j['position_ar'] ?? '') as String,
      pos: (j['position'] ?? '') as String,
      grp: grp,
      dob: j['date_of_birth'] as String?,
      age: (j['age'] as num?)?.toInt(),
      nat: j['nationality'] as String?,
      shirt: (j['shirt_number'] as num?)?.toInt(),
      value: (j['market_value_eur'] as num?)?.toInt(),
      rating: (j['rating_final'] as num?)?.toInt(),
      photo: (j['photo_status'] == 'found') ? j['photo_url'] as String? : null,
      apps: (season['appearances'] as num?)?.toInt(),
      goals: (season['goals'] as num?)?.toInt(),
      assists: (season['assists'] as num?)?.toInt(),
    );
  }
}

/// The league the app shows: the roster the phones ship with, with the
/// server's own club data laid over it wherever the server has players.
///
/// The server only decides who holds which club; it never decides which
/// clubs exist, so an empty or half-filled server still shows the whole
/// league.
LeagueData mergeLeague(LeagueData server, LeagueData roster) {
  final onServer = {for (final c in server.clubs) c.id: c};
  return LeagueData(
    season: roster.season,
    clubs: [
      for (final c in roster.clubs)
        (onServer[c.id]?.players.isNotEmpty ?? false) ? onServer[c.id]! : c,
    ],
  );
}

class AssetLeagueRepository implements LeagueRepository {
  @override
  Future<LeagueData> load() async {
    final raw = await rootBundle.loadString('assets/data/league.json');
    return LeagueData.fromJson(json.decode(raw) as Map<String, dynamic>);
  }
}
