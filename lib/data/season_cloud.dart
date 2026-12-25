import '../core/clock.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// The one season everybody plays.
///
/// Every manager plays the same calendar: `season/current` holds the day the
/// season started, so a manager who signs up on day twenty joins on day twenty
/// and plays the rounds that are left, not a season of his own.
///
/// Clubs are exclusive: `clubs/<clubId>` belongs to the first manager who
/// takes it, written in a transaction so two managers cannot both win it.
enum ClaimOutcome { ok, taken, failed }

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
      _start = ts2 is Timestamp ? ts2.toDate() : appNow();
      return _start;
    } catch (_) {
      return null;
    }
  }

  /// Takes a club for this manager.
  ///
  /// [ClaimOutcome.taken] means somebody else holds it; [ClaimOutcome.failed]
  /// means the server could not be reached or refused the write, which is a
  /// different thing to tell the manager.
  Future<ClaimOutcome> claimClub({
    required String uid,
    required String displayName,
    required int clubId,
  }) async {
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('clubs').doc('$clubId');
      return await db.runTransaction<ClaimOutcome>((tx) async {
        final snap = await tx.get(ref);
        final owner = snap.data()?['uid'];
        if (snap.exists && owner != null && owner != uid) {
          return ClaimOutcome.taken;
        }
        tx.set(ref, {
          'uid': uid,
          'display_name': displayName,
          'club_id': clubId,
          'taken_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return ClaimOutcome.ok;
      });
    } catch (_) {
      return ClaimOutcome.failed;
    }
  }

  /// The club this account already holds, if any. A restored session that
  /// finds no local profile still knows which club it claimed.
  Future<int?> heldClubId(String uid) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('clubs')
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return (snap.docs.first.data()['club_id'] as num?)?.toInt();
    } catch (_) {
      return null;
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

  /// Wipes the one shared season so the launch starts from zero: the shared
  /// start date with every round's results, every club booking, and every
  /// scouting record. One call, run once, when the final version goes out.
  /// The next manager to sign starts the season again on that day.
  Future<bool> resetForLaunch() async {
    try {
      final db = FirebaseFirestore.instance;
      final rounds = await db
          .collection('season')
          .doc(seasonDoc)
          .collection('rounds')
          .get();
      for (final d in rounds.docs) {
        await d.reference.delete();
      }
      await db.collection('season').doc(seasonDoc).delete();
      for (final name in ['clubs', 'scouting']) {
        final snap = await db.collection(name).get();
        for (final d in snap.docs) {
          await d.reference.delete();
        }
      }
      _start = null;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The round the shared calendar is on today: the season opens on the day
  /// the first manager signs and plays one round a day from there.
  int roundFor(DateTime start, {int prepDays = 0, int maxRound = 34}) {
    final now = appNow();
    final day = DateTime(now.year, now.month, now.day)
            .difference(DateTime(start.year, start.month, start.day))
            .inDays +
        1;
    final r = day - prepDays;
    if (r < 1) return 1;
    return r > maxRound ? maxRound : r;
  }
}
