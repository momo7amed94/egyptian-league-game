import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'data/app_state.dart';
import 'data/match_ledger.dart';
import 'data/notifications.dart';
import 'data/media_store.dart';

const bool demoMode = bool.fromEnvironment('DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The game is played sideways, like the manager games it follows.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  if (demoMode) {
    AppState.I.firebaseReady = false;
    await AppState.I.loadDemo();
    final f = Uri.base.queryParameters['formation'];
    if (f != null && f.isNotEmpty) AppState.I.setFormation(f);
    runApp(const EgyptLeagueApp());
    return;
  }
  try {
    await Firebase.initializeApp();
    AppState.I.firebaseReady = true;
    AppState.I.ledger = FirestoreLedger();
    AppState.I.attachAuth();
    await Notifications.I.init();
  } catch (_) {
    AppState.I.firebaseReady = false;
  }
  runApp(const EgyptLeagueApp());
}
