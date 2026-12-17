import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Downloads the full-quality club logos and player photos once, into the
/// app's own documents folder, so every screen works offline afterwards.
/// Files already on disk are skipped, so an interrupted download resumes.
/// Every logo and player photo ships inside the APK.
const bool kMediaBundled = true;

class MediaStore extends ChangeNotifier {
  MediaStore._();
  static final MediaStore I = MediaStore._();

  Directory? _root;
  bool scanning = true;
  bool running = false;
  bool ready = false;
  String? error;
  int done = 0;
  int total = 0;
  int donePlayers = 0;
  int doneLogos = 0;
  int totalPlayers = 0;
  int totalLogos = 0;
  int totalBytes = 0;
  int doneBytes = 0;
  String current = '';

  final List<Map<String, dynamic>> _players = [];
  final List<Map<String, dynamic>> _clubs = [];

  Directory? get root => _root;
  double get progress => total == 0 ? 0.0 : done / total;
  double get megabytes => totalBytes / 1048576;
  double get doneMegabytes => doneBytes / 1048576;

  String playerPath(String id) => '${_root?.path}/players/$id.png';
  String clubPath(int id) => '${_root?.path}/logos/$id.png';

  File? playerFile(String id) {
    if (_root == null) return null;
    final f = File(playerPath(id));
    return f.existsSync() ? f : null;
  }

  File? clubFile(int id) {
    if (_root == null) return null;
    final f = File(clubPath(id));
    return f.existsSync() ? f : null;
  }

  Future<void> init() async {
    if (_root != null) return;
    scanning = true;
    notifyListeners();
    try {
      final docs = await getApplicationDocumentsDirectory();
      _root = Directory('${docs.path}/media');
      await Directory('${_root!.path}/players').create(recursive: true);
      await Directory('${_root!.path}/logos').create(recursive: true);
      final raw = await rootBundle.loadString('assets/data/league.json');
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _players.clear();
      _clubs.clear();
      var bytes = 0;
      for (final c in (j['clubs'] as List).cast<Map<String, dynamic>>()) {
        final id = (c['id'] as num).toInt();
        _clubs.add({
          'id': id,
          'url': 'https://img.a.transfermarkt.technology/wappen/big/$id.png',
          'bytes': 40000,
        });
        bytes += 40000;
        for (final p in (c['players'] as List).cast<Map<String, dynamic>>()) {
          final url = p['photo'] as String?;
          if (url == null) continue;
          _players.add({'id': p['id'], 'url': url, 'bytes': 330000});
          bytes += 330000;
        }
      }
      totalBytes = bytes;
      totalPlayers = _players.length;
      totalLogos = _clubs.length;
      total = _players.length + _clubs.length;
      _countExisting();
    } catch (e) {
      error = e.toString();
    }
    scanning = false;
    notifyListeners();
  }

  void _countExisting() {
    var d = 0;
    var b = 0;
    var dp = 0;
    var dl = 0;
    for (final p in _players) {
      final f = File(playerPath(p['id'] as String));
      if (f.existsSync() && f.lengthSync() > 512) {
        d++;
        dp++;
        b += f.lengthSync();
      }
    }
    for (final c in _clubs) {
      final f = File(clubPath((c['id'] as num).toInt()));
      if (f.existsSync() && f.lengthSync() > 512) {
        d++;
        dl++;
        b += f.lengthSync();
      }
    }
    donePlayers = dp;
    doneLogos = dl;
    done = d;
    doneBytes = b;
    ready = total > 0 && done >= total;
  }

  /// Preview values for the screenshot build only.
  void demoPreview() {
    total = 700;
    totalPlayers = 680;
    totalLogos = 20;
    totalBytes = 232132608;
    done = 182;
    donePlayers = 180;
    doneLogos = 2;
    doneBytes = 60325888;
    scanning = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    _countExisting();
    notifyListeners();
  }

  /// Starts (or resumes) the download. Safe to call repeatedly.
  Future<void> start() async {
    if (running || _root == null) return;
    if (ready) return;
    running = true;
    error = null;
    notifyListeners();

    final pending = <MapEntry<String, Map<String, dynamic>>>[
      for (final p in _players) MapEntry('players', p),
      for (final c in _clubs) MapEntry('logos', c),
    ].where((e) {
      final path = e.key == 'players'
          ? playerPath(e.value['id'] as String)
          : clubPath((e.value['id'] as num).toInt());
      final f = File(path);
      return !(f.existsSync() && f.lengthSync() > 512);
    }).toList();

    final client = http.Client();
    var index = 0;
    var failures = 0;

    Future<void> worker() async {
      while (index < pending.length) {
        final entry = pending[index++];
        final isPlayer = entry.key == 'players';
        final url = entry.value['url'] as String;
        final path = isPlayer
            ? playerPath(entry.value['id'] as String)
            : clubPath((entry.value['id'] as num).toInt());
        current = isPlayer
            ? (entry.value['id'] as String)
            : 'logo-${entry.value['id']}';
        notifyListeners();
        var ok = false;
        for (var attempt = 0; attempt < 2 && !ok; attempt++) {
          try {
            final res = await client
                .get(Uri.parse(url))
                .timeout(const Duration(seconds: 25));
            if (res.statusCode == 200 && res.bodyBytes.length > 512) {
              await File(path).writeAsBytes(res.bodyBytes, flush: true);
              ok = true;
            }
          } catch (_) {
            if (attempt == 0) {
              await Future<void>.delayed(const Duration(milliseconds: 700));
            }
          }
        }
        if (ok) {
          done++;
          if (isPlayer) {
            donePlayers++;
          } else {
            doneLogos++;
          }
          doneBytes += File(path).lengthSync();
        } else {
          failures++;
        }
        notifyListeners();
      }
    }

    try {
      await Future.wait(List.generate(4, (_) => worker()));
    } catch (e) {
      error = e.toString();
    }
    client.close();
    running = false;
    ready = done >= total && total > 0;
    if (!ready) {
      error ??= 'incomplete';
    }
    notifyListeners();
  }
}
