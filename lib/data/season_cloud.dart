import 'package:cloud_firestore/cloud_firestore.dart';

/// The one season everybody plays.
///
/// Every manager plays the same calendar: `season/current` holds the day the
/// season started, so a manager who signs up on day twenty joins on day twenty
/// and plays the rounds that are left, not a season of his own.
///
/// Clubs are exclusive: `clubs/<clubId>` belongs to the first manager who
/// takes it, written in a transaction so two managers cannot both win it.
class SeasonCloud {
  SeasonCloud._();
  static final SeasonCloud I = SeasonCloud._();

  static const String seasonDoc = 'current';

  DateTime? _start;

  DateTime? get start => _start;

  /// Reads the shared season start, creating it the first time anybody signs
  /// up. Returns null when Firestore is not reachable.
  Future<DateTime?> ensureSeasonStart() async {
    if (_start != null) return _start;
    try {
      final ref =
          FirebaseFirestore.instance.collection('season').doc(seasonDoc);
      final snap = await ref.get();
      final ts = snap.data()?['start_date'];
      if (ts is Timestamp) {
        _start = ts.toDate();
        return _start;
      }
      await ref.set({
        'start_date': FieldValue.serverTimestamp(),
        'created_by': null,
      }, SetOptions(merge: true));
      final again = await ref.get();
      final ts2 = again.data()?['start_date'];
      _start = ts2 is Timestamp ? ts2.toDate() : DateTime.now();
      return _start;
    } catch (_) {
      return null;
    }
  }

  /// Takes a club for this manager. False when somebody else already has it.
  Future<bool> claimClub({
    required String uid,
    required String displayName,
    required int clubId,
  }) async {
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('clubs').doc('$clubId');
      return await db.runTransaction<bool>((tx) async {
        final snap = await tx.get(ref);
        final owner = snap.data()?['uid'];
        if (snap.exists && owner != null && owner != uid) return false;
        tx.set(ref, {
          'uid': uid,
          'display_name': displayName,
          'club_id': clubId,
          'taken_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return true;
      });
    } catch (_) {
      return false;
    }
  }

  /// Which club each manager holds: club id -> display name.
  Future<Map<int, String>> takenClubs() async {
    final out = <int, String>{};
    try {
      final snap = await FirebaseFirestore.instance.collection('clubs').get();
      for (final d in snap.docs) {
        final clubId = (d.data()['club_id'] as num?)?.toInt();
        final name = (d.data()['display_name'] as String?)?.trim() ?? '';
        if (clubId == null) continue;
        out[clubId] = name;
      }
    } catch (_) {
      // Offline: the pick screen falls back to showing every club.
    }
    return out;
  }

  /// The results already written for a round by the managers' devices.
  Future<Map<String, String>> roundResults(int round) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('season')
          .doc(seasonDoc)
          .collection('rounds')
          .doc('$round')
          .get();
      final raw = snap.data()?['results'];
      if (raw is Map) {
        return raw.map((k, v) => MapEntry('$k', '$v'));
      }
    } catch (_) {}
    return const {};
  }

  /// Writes the results this device simulated. A fixture that already has a
  /// result stays as it is: the first device to write it wins.
  Future<void> writeRoundResults(
      int round, Map<String, String> mine) async {
    if (mine.isEmpty) return;
    try {
      final ref = FirebaseFirestore.instance
          .collection('season')
          .doc(seasonDoc)
          .collection('rounds')
          .doc('$round');
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final raw = snap.data()?['results'];
        final existing = <String, dynamic>{
          if (raw is Map) ...raw.map((k, v) => MapEntry('$k', v)),
        };
        var changed = false;
        mine.forEach((k, v) {
          if (!existing.containsKey(k)) {
            existing[k] = v;
            changed = true;
          }
        });
        if (!changed) return;
        tx.set(ref, {'results': existing, 'updated_at': FieldValue.serverTimestamp()},
            SetOptions(merge: true));
      });
    } catch (_) {}
  }

  /// The round the shared calendar is on today: the season opens with three
  /// preparation days and plays one round a day after that.
  int roundFor(DateTime start, {int prepDays = 3, int maxRound = 34}) {
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day)
            .difference(DateTime(start.year, start.month, start.day))
            .inDays +
        1;
    final r = day - prepDays;
    if (r < 1) return 1;
    return r > maxRound ? maxRound : r;
  }
}
