import '../core/clock.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Tells the manager when somebody else signs up and picks a club.
///
/// Cost: it reads only the profiles created after the last time this device
/// looked (`joined_at`), twenty at most, and it moves that mark forward, so a
/// restart never re-reads the whole collection.
/// Privacy: it shows only the display name the other manager chose and the
/// club — never an email or anything else from their account.
class ManagersWatcher {
  ManagersWatcher({required this.onNew});

  final void Function(String name, int clubId) onNew;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  DateTime? _since;

  Future<void> start() async {
    final me = _me();
    if (me == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .get();
      final seen = doc.data()?['managers_seen_at'];
      _since = seen is Timestamp ? seen.toDate() : appNow();
    } catch (_) {
      _since = appNow();
    }
    listen();
  }

  void listen() {
    final me = _me();
    if (me == null) return;
    _sub?.cancel();
    _sub = FirebaseFirestore.instance
        .collection('users')
        .where('joined_at',
            isGreaterThan: Timestamp.fromDate(_since ?? appNow()))
        .orderBy('joined_at')
        .limit(20)
        .snapshots()
        .listen((snap) {
      for (final d in snap.docs) {
        if (d.id == me.uid) continue;
        final data = d.data();
        final clubId = (data['club_id'] as num?)?.toInt();
        final name = (data['display_name'] as String?)?.trim() ?? '';
        if (clubId == null || name.isEmpty) continue;
        onNew(name, clubId);
      }
      if (snap.docs.isEmpty) return;
      final last = snap.docs.last.data()['joined_at'];
      if (last is Timestamp) {
        _since = last.toDate();
        FirebaseFirestore.instance
            .collection('users')
            .doc(me.uid)
            .set({'managers_seen_at': last}, SetOptions(merge: true))
            .catchError((_) {});
      }
    });
  }

  User? _me() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }
}
