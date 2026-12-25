@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/team/player_sheet.dart';
import 'package:egyptleague/features/team/squad_screen.dart';
import 'package:egyptleague/features/team/training_screen.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/widgets/common.dart';

/// Sheets and dialogs that threw, would not open, or pushed their primary
/// action off screen — at any of the three device sizes.
final List<String> dialogProblems = [];

Size _size = const Size(844, 390);
String _sizeName = '844x390';
const _sizes = <(String, Size)>[
  ('844x390', Size(844, 390)), // phone, landscape
  ('1280x800', Size(1280, 800)), // tablet, landscape
  ('1600x900', Size(1600, 900)), // web window
];

Finder byKeyPrefix(String prefix) => find.byWidgetPredicate(
    (w) => w.key is ValueKey && (w.key as ValueKey).value.toString().startsWith(prefix));

Widget _wrap(Widget child) => MaterialApp(
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

/// Decodes every image on screen before the frame is taken, so a golden shows
/// the club crest and the player photo the phone shows — not an empty circle.
Future<void> settleImages(WidgetTester t) async {
  // Two passes: a list can build more children after the first decode, and
  // those images need a frame of their own before the frame is captured.
  for (var pass = 0; pass < 2; pass++) {
    await t.pump(const Duration(milliseconds: 120));
    await _decodeImages(t);
  }
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _decodeImages(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      final w = e.widget as Image;
      try {
        await precacheImage(w.image, e);
      } catch (_) {
        // A missing file falls back to the widget's own placeholder.
      }
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final f in ['Almarai-400.ttf', 'Almarai-700.ttf']) {
      final loader = FontLoader(f.contains('700') ? 'Almarai-Bold' : 'Almarai')
        ..addFont(
          Future.value(
            ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync()),
          ),
        );
      await loader.load();
    }
    final sdk = Platform.environment['FLUTTER_ROOT'];
    for (final path in [
      if (sdk != null)
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      'build/flutter_assets/fonts/MaterialIcons-Regular.otf',
    ]) {
      final f = File(path);
      if (f.existsSync()) {
        await (FontLoader('MaterialIcons')
              ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
            .load();
        break;
      }
    }
    // Frozen clock: a frame is the same on every run, so the golden compares
    // byte for byte instead of drifting with the wall clock.
    freezeClock(DateTime(2026, 12, 24, 18, 30));
    final s = AppState.I;
    await s.loadDemo();
    s.fillLineupByPosition();
    s.seasonStart = DateTime.now().subtract(const Duration(days: 5));
    s.currentRound = 2;
    s.syncToNow();
  });

  /// Opens a sheet on top of [screen] by tapping [open], then captures the
  /// whole screen. A sheet that never opened, a layout exception, or a primary
  /// action outside the screen all count as failures.
  Future<void> sheet(WidgetTester t, String name, Widget screen,
      Future<void> Function(WidgetTester) open) async {
    t.view.physicalSize = _size;
    t.view.devicePixelRatio = 1.0;
    // Drop whatever the previous case left open: a stale modal barrier would
    // eat the next tap and look like a sheet that never opened.
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    await t.pumpWidget(
        _wrap(KeyedSubtree(key: ValueKey('dlg-$name-$_sizeName'), child: screen)));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    try {
      await open(t);
    } catch (e) {
      dialogProblems.add('$name@$_sizeName: could not open (${e.runtimeType})');
      return;
    }
    for (var i = 0; i < 16 && find.byType(BottomSheet).evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 150));
    }
    if (find.byType(BottomSheet).evaluate().isEmpty) {
      dialogProblems.add('$name@$_sizeName: no sheet opened');
    }
    final err = t.takeException();
    if (err != null) {
      dialogProblems.add('$name@$_sizeName: ${err.toString().split('\n').first}');
    }
    // A primary action must be fully inside the screen.
    final screenRect = Offset.zero & _size;
    for (final f in [
      find.descendant(
          of: find.byType(BottomSheet), matching: find.byType(GoldButton)),
      find.descendant(
          of: find.byType(BottomSheet), matching: find.byType(FilledButton)),
    ]) {
      for (final e in f.evaluate()) {
        final box = e.renderObject as RenderBox?;
        if (box == null || !box.hasSize) continue;
        final rect = box.localToGlobal(Offset.zero) & box.size;
        if (!screenRect.contains(rect.topLeft) ||
            !screenRect.contains(rect.bottomRight - const Offset(1, 1))) {
          dialogProblems.add(
              '$name@$_sizeName: primary action outside the screen ($rect)');
        }
      }
    }
    await settleImages(t);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/dialogs/${name}_$_sizeName.png'));
  }

  Future<void> runCases(WidgetTester t) async {
      final s = AppState.I;
      final me = s.club!;

      // The club picker's confirmation sheet: the one that clipped its button.
      await sheet(t, 'club_confirm', const ClubPickScreen(), (t) async {
        await t.tap(byKeyPrefix('club-tile-').first);
        await t.pump(const Duration(milliseconds: 400));
      });

      await sheet(t, 'player_sheet', const SquadScreen(), (t) async {
        showPlayerSheet(
          t.element(find.byType(SquadScreen)),
          me.players.first,
          me,
        );
        await t.pump(const Duration(milliseconds: 400));
      });

      await sheet(t, 'squad_pick', const SquadScreen(), (t) async {
        final f = byKeyPrefix('slot-tile-').first;
        await t.ensureVisible(f);
        await t.pump(const Duration(milliseconds: 200));
        await t.tap(f);
        await t.pump(const Duration(milliseconds: 400));
      });

      await sheet(t, 'formation_pick', const FormationScreen(), (t) async {
        final f = byKeyPrefix('slot-tile-').first;
        await t.ensureVisible(f);
        await t.pump(const Duration(milliseconds: 200));
        await t.tap(f);
        await t.pump(const Duration(milliseconds: 400));
      });

      await sheet(t, 'training_sheet', const TrainingScreen(), (t) async {
        await t.tap(byKeyPrefix('train-slot-').first);
        await t.pump(const Duration(milliseconds: 400));
      });

      await sheet(t, 'market_filters', const MarketScreen(), (t) async {
        await t.tap(find.byIcon(Icons.tune).first);
        await t.pump(const Duration(milliseconds: 400));
      });
  }

  for (final entry in _sizes) {
    testWidgets('dialogs fit ${entry.$1}', (t) async {
      _sizeName = entry.$1;
      _size = entry.$2;
      await runCases(t);
      // ignore: avoid_print
      print('DIALOG_PROBLEMS@$_sizeName: ${dialogProblems.length}');
      for (final p in dialogProblems) {
        // ignore: avoid_print
        print('DIALOG_PROBLEM $p');
      }
      expect(dialogProblems, isEmpty);
    });
  }
}
