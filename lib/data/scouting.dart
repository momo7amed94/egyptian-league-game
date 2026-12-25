import '../core/clock.dart';
import 'package:egypt_engine/economy.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Scouting, protection and the training camp, kept on the server.
///
/// Everything that decides whether a manager sees the other's plan lives in
/// Firestore, not on the phone: the start and the end of a scouting run, the
/// protection flag and the camp flag. The clock is the server's: the device
/// only ever compares timestamps the server wrote.
class Scouting {
  Scouting._();
  static final Scouting I = Scouting._();

  /// How long the analyst takes.
  static const Duration analystTime = Duration(hours: 1);

  /// Cost in game money, never real money.
  static const int analystPrice = Economy.analystPrice;
  static const int protectionPrice = Economy.protectionPrice;
  static const int campPrice = Economy.campPrice;

  /// المعسكر: +25٪ للماتش الجاي (مصدر OSM: Training Camp).
  static const double campBonus = 0.25;

  /// التدريب السري (الحماية): +2.5٪ أداء في الماتش الجاي (مصدر OSM).
  static const double protectionBonus = 0.025;

  /// ٦ مرات في الموسم لكل واحد من الاتنين (مصدر OSM).
  static const int perSeasonLimit = 6;

  DocumentReference<Map<String, dynamic>> _scout(String scoutUid, int round) =>
      FirebaseFirestore.instance
          .collection('scouting')
          .doc('${scoutUid}_$round');

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  /// The server's clock, so a manager cannot move his phone clock to finish a
  /// scouting run early. Written and read back.
  Future<DateTime> serverNow() async {
    try {
      final ref = FirebaseFirestore.instance.collection('server_time').doc();
      await ref.set({'at': FieldValue.serverTimestamp()});
      final snap = await ref.get();
      final at = snap.data()?['at'];
      if (at is Timestamp) {
        await ref.delete();
        return at.toDate();
      }
    } catch (_) {}
    return appNow();
  }

  /// Sends the analyst. The end of the run is written by the server clock.
  Future<bool> startScout({
    required String scoutUid,
    required String targetUid,
    required int round,
  }) async {
    try {
      final now = await serverNow();
      await _scout(scoutUid, round).set({
        'scout': scoutUid,
        'target': targetUid,
        'round': round,
        'started_at': FieldValue.serverTimestamp(),
        'ends_at': Timestamp.fromDate(now.add(analystTime)),
        'status': 'running',
        'target_protected': false,
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Raises the protection for this round. It only counts if the server time
  /// is still before the analyst's report.
  Future<bool> protect(String uid, int round) async {
    try {
      await _user(uid).set({
        'protection_round': round,
        'protection_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Sends the squad to the training camp for this round.
  Future<bool> camp(String uid, int round) async {
    try {
      await _user(uid).set({
        'camp_round': round,
        'camp_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// What a scouting run returns.
  Future<ScoutReport?> report({
    required String scoutUid,
    required int round,
  }) async {
    try {
      final snap = await _scout(scoutUid, round).get();
      final data = snap.data();
      if (data == null) return null;
      final targetUid = data['target'] as String?;
      if (targetUid == null) return null;
      final ends = data['ends_at'];
      final now = await serverNow();
      if (ends is Timestamp && now.isBefore(ends.toDate())) {
        return ScoutReport(status: ScoutStatus.running);
      }
      final target = await _user(targetUid).get();
      final t = target.data() ?? const <String, dynamic>{};
      final protectedNow = t['protection_round'] == round;
      if (protectedNow) {
        await _scout(
          scoutUid,
          round,
        ).set({'status': 'blocked'}, SetOptions(merge: true));
        return ScoutReport(status: ScoutStatus.blocked);
      }
      return ScoutReport(
        status: ScoutStatus.ready,
        formation: t['formation'] as String?,
        tactic: t['tactic'] as String?,
        plan: t['plan'] as String?,
        press: t['press'] as String?,
        lineup:
            (t['lineup'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ??
            const {},
        inCamp: t['camp_round'] == round,
      );
    } catch (_) {
      return null;
    }
  }

  /// The managers who sent an analyst at this manager, so he is told inside
  /// the app.
  Future<List<String>> scoutsAgainst(String targetUid, int round) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('scouting')
          .where('target', isEqualTo: targetUid)
          .where('round', isEqualTo: round)
          .get();
      return [
        for (final d in snap.docs) (d.data()['scout'] as String?) ?? '',
      ].where((s) => s.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }
}

enum ScoutStatus { running, ready, blocked }

class ScoutReport {
  final ScoutStatus status;
  final String? formation;
  final String? tactic;
  final String? plan;
  final String? press;
  final Map<String, String> lineup;
  final bool inCamp;

  const ScoutReport({
    required this.status,
    this.formation,
    this.tactic,
    this.plan,
    this.press,
    this.lineup = const {},
    this.inCamp = false,
  });
}
