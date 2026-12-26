@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/widgets/app_menu.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/extra/scouting_screen.dart';
import 'package:egyptleague/features/market/scout_screen.dart';
import 'package:egyptleague/features/extra/coach_tools_screen.dart';
import 'package:egyptleague/features/team/player_screen.dart';
import 'package:egyptleague/features/extra/extra_screens.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/team/specialists_screen.dart';
import 'package:egyptleague/features/team/detailed_tactics_screen.dart';
import 'package:egyptleague/features/team/tactics_screen.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/team/squad_screen.dart';
import 'package:egyptleague/features/matches/friendlies_screen.dart';
import 'package:egyptleague/widgets/common.dart';
import 'package:egyptleague/features/shell/app_shell.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/features/home/home_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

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
    // The icon font is not in the test bundle by default: without it every
    // icon renders as an empty box in the screenshots.
    final sdk = Platform.environment['FLUTTER_ROOT'];
    final iconPaths = [
      if (sdk != null)
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      'build/flutter_assets/fonts/MaterialIcons-Regular.otf',
    ];
    for (final path in iconPaths) {
      final f = File(path);
      if (f.existsSync()) {
        await (FontLoader('MaterialIcons')
              ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
            .load();
        break;
      }
    }
    await AppState.I.loadDemo();
    AppState.I.fillLineupByPosition();
    // A season already under way, so the next opponent and his report exist.
    AppState.I.seasonStart = DateTime.now().subtract(const Duration(days: 3));
    AppState.I.currentRound = 2;
  });

  testWidgets('shot: analyst screen', (t) async {
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ScoutingScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(ScoutingScreen),
      matchesGoldenFile('goldens/analyst_screen.png'),
    );
  });

  testWidgets('shot: scout screen', (t) async {
    final s = AppState.I;
    s.budget = 90000000;
    s.scoutEndsAt = null;
    s.scoutIds.clear();
    s.currentRound = 3;
    s.scoutRound = 0;
    s.sendScout(group: 'MID', minRating: 65);
    s.scoutEndsAt = DateTime.now().subtract(const Duration(minutes: 1));
    t.view.physicalSize = const Size(420, 1500);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ScoutScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(ScoutScreen),
      matchesGoldenFile('goldens/scout_screen.png'),
    );
  });

  testWidgets('shot: coach tools screen', (t) async {
    final s = AppState.I;
    final club = s.club!;
    s.injuryDays[club.players[2].id] = 2;
    s.injuryDays[club.players[5].id] = 1;
    s.banDays[club.players[7].id] = 2;
    t.view.physicalSize = const Size(420, 1200);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const CoachToolsScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(CoachToolsScreen),
      matchesGoldenFile('goldens/coach_tools.png'),
    );
  });

  testWidgets('shot: stadium screen', (t) async {
    AppState.I.setStadiumName('استاد المغاغة');
    t.view.physicalSize = const Size(420, 1200);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const StadiumScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(StadiumScreen),
      matchesGoldenFile('goldens/stadium.png'),
    );
  });

  testWidgets('shot: player screen', (t) async {
    final s = AppState.I;
    final p = s.club!.players.firstWhere(
      (x) => (x.age ?? 0) >= 33,
      orElse: () => s.club!.players.first,
    );
    s.form[p.id] = 72;
    t.view.physicalSize = const Size(420, 1000);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(PlayerScreen(player: p)));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    await expectLater(
      find.byType(PlayerScreen),
      matchesGoldenFile('goldens/player_screen.png'),
    );
  });

  testWidgets('shot: club pick screen', (t) async {
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    // The crests are real asset images; give the bundle a real moment to
    // decode them, otherwise the frame shows empty circles.
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await expectLater(
      find.byType(ClubPickScreen),
      matchesGoldenFile('goldens/club_pick.png'),
    );
  });

  testWidgets('shot: tactics screen for Ceramica', (t) async {
    final c = AppState.I.clubById(57439);
    if (c != null) AppState.I.club = c;
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const TacticsScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await expectLater(
      find.byType(TacticsScreen),
      matchesGoldenFile('goldens/tactics_ceramica.png'),
    );
  });

  testWidgets('shot: captain sheet lists each man once', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    // A bad saved lineup: the same man left in three slots.
    final keys = s0.slots.map((x) => x.key).toList();
    final dup = c!.players.first;
    s0.lineup.clear();
    s0.lineup[keys[0]] = dup.id;
    s0.lineup[keys[1]] = dup.id;
    s0.lineup[keys[2]] = dup.id;
    s0.fillEmptySlots();
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    // The captain picker lives on the specialists screen now.
    await t.pumpWidget(_wrap(const SpecialistsScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.tap(find.text('الكابتن').first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/captain_sheet.png'),
    );
  });

  // Responsive check: the same screen at three real device widths.
  for (final size in const [
    Size(390, 844), // phone
    Size(834, 1112), // tablet
    Size(1280, 900), // desktop
  ]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('shot: formation screen at $name', (t) async {
      final s0 = AppState.I;
      final c = s0.clubById(57439);
      if (c != null) s0.club = c;
      s0.dedupeLineup();
      s0.fillEmptySlots();
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(_wrap(const FormationScreen()));
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
      await expectLater(
        find.byType(FormationScreen),
        matchesGoldenFile('goldens/formation_$name.png'),
      );
    });
  }

  testWidgets('shot: slot picker shows position, age, fitness, availability', (
    t,
  ) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    s0.lineup.clear();
    s0.fillEmptySlots();
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const FormationScreen()));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.tap(find.byType(PlayerAvatar).first);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/slot_picker.png'),
    );
  });

  testWidgets('shot: the menu holds every section', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    t.view.physicalSize = const Size(420, 900);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const AppShell()));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.tap(find.byType(MenuButton).first);
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/menu.png'),
    );
  });

  testWidgets('shot: market filter sheet', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    t.view.physicalSize = const Size(420, 1000);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const MarketScreen()));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('فلاتر'));
    await t.pumpAndSettle();
    await t.tap(find.text('80+'));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/market_filters.png'),
    );
  });

  testWidgets('shot: line instructions and pressing', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const DetailedTacticsScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.scrollUntilVisible(
      find.text('تعليمات الخطوط'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/line_instructions.png'),
    );
  });

  testWidgets('shot: squad empty on the first day', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    s0.lineup.clear();
    t.view.physicalSize = const Size(1112, 834);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const SquadScreen()));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await expectLater(
      find.byType(SquadScreen),
      matchesGoldenFile('goldens/squad_empty.png'),
    );
  });

  for (final size in const [
    Size(844, 390),
    Size(1112, 834),
    Size(1280, 900),
  ]) {
    testWidgets('shot: friendlies at ${size.width.toInt()}x${size.height.toInt()}',
        (t) async {
      final s0 = AppState.I;
      final c = s0.clubById(57439);
      if (c != null) s0.club = c;
      s0.lineup.clear();
      s0.fillLineupByPosition();
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(_wrap(const FriendliesScreen()));
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
      await expectLater(
        find.byType(FriendliesScreen),
        matchesGoldenFile(
          'goldens/friendlies_${size.width.toInt()}x${size.height.toInt()}.png',
        ),
      );
    });
  }

  for (final size in const [
    Size(844, 390),
    Size(1112, 834),
    Size(1280, 900),
  ]) {
    testWidgets('shot: squad at ${size.width.toInt()}x${size.height.toInt()}',
        (t) async {
      final s0 = AppState.I;
      final c = s0.clubById(57439);
      if (c != null) s0.club = c;
      s0.lineup.clear();
      s0.fillLineupByPosition();
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(_wrap(const SquadScreen()));
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
      await expectLater(
        find.byType(SquadScreen),
        matchesGoldenFile(
          'goldens/squad_${size.width.toInt()}x${size.height.toInt()}.png',
        ),
      );
    });
  }

  for (final size in const [
    Size(844, 390),
    Size(1112, 834),
    Size(1280, 900),
  ]) {
    testWidgets('shot: home at ${size.width.toInt()}x${size.height.toInt()}',
        (t) async {
      final s0 = AppState.I;
      final c = s0.clubById(57439);
      if (c != null) s0.club = c;
      s0.lineup.clear();
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(_wrap(const HomeScreen()));
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
      await expectLater(
        find.byType(HomeScreen),
        matchesGoldenFile(
          'goldens/home_${size.width.toInt()}x${size.height.toInt()}.png',
        ),
      );
    });
  }

  testWidgets('shot: market filter sheet', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    t.view.physicalSize = const Size(420, 1000);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const MarketScreen()));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('فلاتر'));
    await t.pumpAndSettle();
    await t.tap(find.text('80+'));
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/market_filters.png'),
    );
  });

  testWidgets('shot: line instructions and pressing', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    t.view.physicalSize = const Size(420, 1180);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const DetailedTacticsScreen()));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.scrollUntilVisible(
      find.text('تعليمات الخطوط'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/line_instructions.png'),
    );
  });

  testWidgets('shot: home page says what to do now', (t) async {
    final s0 = AppState.I;
    final c = s0.clubById(57439);
    if (c != null) s0.club = c;
    s0.lineup.clear();
    s0.fillEmptySlots();
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    await t.pumpWidget(_wrap(const HomeScreen()));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home_now.png'),
    );
  });
}
