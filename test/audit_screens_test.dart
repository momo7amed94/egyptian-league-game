@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/clock.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/extra/board_screen.dart';
import 'package:egyptleague/features/extra/club_log_screen.dart';
import 'package:egyptleague/features/league/club_page_screen.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/extra/numbers_screens.dart';
import 'package:egyptleague/features/extra/coach_tools_screen.dart';
import 'package:egyptleague/features/extra/cup_screen.dart';
import 'package:egyptleague/features/team/detailed_tactics_screen.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/matches/friendlies_screen.dart';
import 'package:egyptleague/features/home/home_screen.dart';
import 'package:egyptleague/features/extra/league_chat_screen.dart';
import 'package:egyptleague/features/extra/league_news_screen.dart';
import 'package:egyptleague/features/league/league_screen.dart';
import 'package:egyptleague/features/stats/league_tabs.dart';
import 'package:egyptleague/features/matches/live_match_screen.dart';
import 'package:egyptleague/features/auth/login_screen.dart';
import 'package:egyptleague/features/extra/managers_screen.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/features/matches/match_result_screen.dart';
import 'package:egyptleague/features/matches/match_stats_screen.dart';
import 'package:egyptleague/features/matches/match_studio_screen.dart';
import 'package:egyptleague/features/matches/match_view_screen.dart';
import 'package:egyptleague/features/matches/matches_screen.dart';
import 'package:egyptleague/features/extra/messages_screen.dart';
import 'package:egyptleague/features/extra/missions_screen.dart';
import 'package:egyptleague/features/extra/my_transfers_screen.dart';
import 'package:egyptleague/features/extra/notifications_screen.dart';
import 'package:egyptleague/features/market/offers_screen.dart';
import 'package:egyptleague/features/team/player_screen.dart';
import 'package:egyptleague/features/profile/profile_screen.dart';
import 'package:egyptleague/features/extra/records_screen.dart';
import 'package:egyptleague/features/market/scout_screen.dart';
import 'package:egyptleague/features/extra/scouting_screen.dart';
import 'package:egyptleague/features/extra/season_xi_screen.dart';
import 'package:egyptleague/features/settings/settings_screen.dart';
import 'package:egyptleague/features/team/specialists_screen.dart';
import 'package:egyptleague/features/extra/sponsors_screen.dart';
import 'package:egyptleague/features/team/squad_screen.dart';
import 'package:egyptleague/features/extra/more_screens.dart';
import 'package:egyptleague/features/extra/store_screen.dart';
import 'package:egyptleague/features/team/tactics_screen.dart';
import 'package:egyptleague/features/team/team_screen.dart';
import 'package:egyptleague/features/team/training_screen.dart';
import 'package:egyptleague/features/extra/extra_screens.dart';
import 'package:egyptleague/features/team/game_plan_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

/// Screens that threw while laying out. Every screen is checked at the three
/// device families the app is built for, so a phone-only layout cannot pass.
final List<String> auditProblems = [];
Size _size = const Size(844, 390);
String _sizeName = '844x390';
const _sizes = <(String, Size)>[
  ('844x390', Size(844, 390)),    // phone, landscape
  ('1280x800', Size(1280, 800)),  // tablet, landscape
  ('1600x900', Size(1600, 900)),  // web window
];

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

  Future<void> shot(WidgetTester t, String name, Widget screen) async {
    t.view.physicalSize = _size;
    t.view.devicePixelRatio = 1.0;
    // A fresh key every time: without it Flutter reuses the previous State and
    // the next screen keeps the old tab.
    await t.pumpWidget(_wrap(KeyedSubtree(
        key: ValueKey('audit-$name'), child: screen)));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    final err = t.takeException();
    if (err != null) {
      auditProblems.add('$name: ${err.toString().split('\n').first}');
      if (name == 'match_studio') {
        // ignore: avoid_print
        print('STUDIO_ERR ${err.toString()}');
      }
    }
    await settleImages(t);
    await expectLater(
        find.byWidgetPredicate((w) => w.runtimeType == screen.runtimeType),
        matchesGoldenFile('goldens/audit/${name}_$_sizeName.png'));
  }

  testWidgets('audit: all screens at phone, tablet and web sizes', (t) async {
    for (final entry in _sizes) {
    _sizeName = entry.$1;
    _size = entry.$2;
    final s = AppState.I;
    final me = s.club!;
    final other = s.clubs.firstWhere((c) => c.id != me.id);
    final fixture = s.myFixture ?? s.schedule.first;
    final result = s.results[fixture.id];

    await shot(t, 'home', const HomeScreen());
    await shot(t, 'login', const LoginScreen());
    await shot(t, 'club_pick', const ClubPickScreen());
    await shot(t, 'profile', const ProfileScreen());
    await shot(t, 'settings', const SettingsScreen());
    await shot(t, 'team', const TeamScreen());
    await shot(t, 'squad', const SquadScreen());
    await shot(t, 'formation', const FormationScreen());
    await shot(t, 'tactics', const TacticsScreen());
    await shot(t, 'detailed_tactics', const DetailedTacticsScreen());
    await shot(t, 'game_plan', const GamePlanScreen());
    await shot(t, 'specialists', const SpecialistsScreen());
    await shot(t, 'training', const TrainingScreen());
    await shot(t, 'matches', const MatchesScreen());
    await shot(t, 'friendlies', const FriendliesScreen());
    await shot(t, 'league', const LeagueScreen());
    await shot(t, 'league_tabs', const LeagueTabsScreen());
    await shot(t, 'cup', const CupScreen());
    await shot(t, 'cup_super', const CupScreen(initialTab: 1));
    await shot(t, 'market', const MarketScreen());
    await shot(t, 'offers', const OffersScreen());
    await shot(t, 'my_transfers', const MyTransfersScreen());
    await shot(t, 'transfers', const TransfersScreen());
    await shot(t, 'scout', const ScoutScreen());
    await shot(t, 'scouting', const ScoutingScreen());
    await shot(t, 'coach_tools', const CoachToolsScreen());
    await shot(t, 'board', const BoardScreen());
    await shot(t, 'club_log', const ClubLogScreen());
    await shot(t, 'stadium', const StadiumScreen());
    await shot(t, 'sponsors', const SponsorsScreen());
    await shot(t, 'store', const StoreScreen());
    await shot(t, 'missions', const MissionsScreen());
    await shot(t, 'messages', const MessagesScreen());
    await shot(t, 'notifications', const NotificationsScreen());
    await shot(t, 'league_chat', const LeagueChatScreen());
    await shot(t, 'league_news', const LeagueNewsScreen());
    await shot(t, 'news', const NewsScreen());
    await shot(t, 'records', const RecordsScreen());
    await shot(t, 'season_xi', const SeasonXiScreen());
    await shot(t, 'managers', const ManagersScreen());
    await shot(t, 'numbers', const SeasonNumbersScreen());
    await shot(t, 'season_summary', const SeasonSummaryScreen());
    await shot(t, 'split_standings', const SplitStandingsScreen());
    await shot(t, 'club_value', const ClubValueScreen());
    await shot(t, 'competitiveness', const CompetitivenessScreen());
    await shot(t, 'development', const DevelopmentScreen());
    await shot(t, 'finance', const FinanceScreen());
    await shot(t, 'squad_size', const SquadSizeScreen());
    await shot(t, 'player', PlayerScreen(player: me.players.first));
    await shot(t, 'club_page', ClubPageScreen(clubId: other.id));
    await shot(t, 'match_studio', MatchStudioScreen(fixture: fixture));
    if (result != null) {
      await shot(t, 'match_view', MatchViewScreen(fixture: fixture, result: result));
      await shot(t, 'match_result', MatchResultScreen(fixture: fixture));
      await shot(t, 'match_stats', MatchStatsScreen(fixture: fixture));
      await shot(t, 'live_match', LiveMatchScreen(fixture: fixture));
    }
    // The tabs live inside the statistics screen's scrolling body.
    for (var tab = 0; tab < 10; tab++) {
      await shot(
        t,
        'league_tab_$tab',
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            children: [LeagueTabs(initialTab: tab)],
          ),
        ),
      );
    }
    }
    // ignore: avoid_print
    print('AUDIT_PROBLEMS: ${auditProblems.length}');
    for (final p in auditProblems) {
      // ignore: avoid_print
      print('PROBLEM $p');
    }
    // Zero regression: a screen that starts overflowing fails the suite. The
    // one entry below is the only known defect left, and it goes away with its
    // fix (1 logical pixel in the match studio at 844x390).
    final unexplained = auditProblems;
    expect(unexplained, isEmpty,
        reason: 'screens overflow at phone, tablet or web size: $unexplained');
  });
}
