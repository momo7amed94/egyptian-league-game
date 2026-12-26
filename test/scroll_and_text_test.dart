import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/auth/login_screen.dart';
import 'package:egyptleague/features/extra/board_screen.dart';
import 'package:egyptleague/features/extra/club_log_screen.dart';
import 'package:egyptleague/features/extra/coach_tools_screen.dart';
import 'package:egyptleague/features/extra/extra_screens.dart';
import 'package:egyptleague/features/extra/league_chat_screen.dart';
import 'package:egyptleague/features/extra/league_news_screen.dart';
import 'package:egyptleague/features/extra/managers_screen.dart';
import 'package:egyptleague/features/extra/messages_screen.dart';
import 'package:egyptleague/features/extra/missions_screen.dart';
import 'package:egyptleague/features/extra/more_screens.dart';
import 'package:egyptleague/features/extra/my_transfers_screen.dart';
import 'package:egyptleague/features/extra/notifications_screen.dart';
import 'package:egyptleague/features/extra/numbers_screens.dart';
import 'package:egyptleague/features/extra/records_screen.dart';
import 'package:egyptleague/features/extra/scouting_screen.dart';
import 'package:egyptleague/features/extra/season_xi_screen.dart';
import 'package:egyptleague/features/extra/sponsors_screen.dart';
import 'package:egyptleague/features/extra/store_screen.dart';
import 'package:egyptleague/features/extra/cup_screen.dart';
import 'package:egyptleague/features/home/home_screen.dart';
import 'package:egyptleague/features/league/league_screen.dart';
import 'package:egyptleague/features/market/market_screen.dart';
import 'package:egyptleague/features/market/offers_screen.dart';
import 'package:egyptleague/features/market/scout_screen.dart';
import 'package:egyptleague/features/matches/friendlies_screen.dart';
import 'package:egyptleague/features/matches/live_match_screen.dart';
import 'package:egyptleague/features/matches/match_result_screen.dart';
import 'package:egyptleague/features/matches/match_stats_screen.dart';
import 'package:egyptleague/features/matches/match_studio_screen.dart';
import 'package:egyptleague/features/matches/match_view_screen.dart';
import 'package:egyptleague/features/matches/matches_screen.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/profile/profile_screen.dart';
import 'package:egyptleague/features/settings/settings_screen.dart';
import 'package:egyptleague/features/stats/league_tabs.dart';
import 'package:egyptleague/features/team/detailed_tactics_screen.dart';
import 'package:egyptleague/features/team/formation_screen.dart';
import 'package:egyptleague/features/team/game_plan_screen.dart';
import 'package:egyptleague/features/team/specialists_screen.dart';
import 'package:egyptleague/features/team/squad_screen.dart';
import 'package:egyptleague/features/team/team_screen.dart';
import 'package:egyptleague/features/team/training_screen.dart';

/// Two rules the manager set, checked on every screen that can be built on its
/// own:
///   1. no text under 15 logical pixels, anywhere on the page;
///   2. nothing stays fixed at the top — the header rides with the scroll.
/// A screen added to this list keeps both rules for good.
Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Directionality(textDirection: TextDirection.rtl, child: child),
    );

/// Every size the screen actually paints as words, smallest first. A span
/// inherits its parent's style, and an icon is a glyph in a font of its own,
/// so neither counts as its own piece of text.
void _collect(InlineSpan span, TextStyle? inherited, List<double> out) {
  final style = span.style ?? inherited;
  if (span is TextSpan) {
    final words = span.text?.trim() ?? '';
    if (words.isNotEmpty &&
        style?.fontFamily != 'MaterialIcons' &&
        style?.fontSize != null) {
      out.add(style!.fontSize!);
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      _collect(child, style, out);
    }
  }
}

List<double> _fontSizes(WidgetTester t) {
  final out = <double>[];
  for (final e in find.byType(RichText).evaluate()) {
    _collect((e.widget as RichText).text, null, out);
  }
  out.sort();
  return out;
}

/// The topmost piece of text on the page, and where it sits.
(double, String)? _topText(WidgetTester t) {
  (double, String)? best;
  for (final e in find.byType(RichText).evaluate()) {
    final rt = e.widget as RichText;
    final style = rt.text.style;
    if (style?.fontFamily == 'MaterialIcons') continue;
    final label = rt.text.toPlainText().trim();
    if (label.isEmpty) continue;
    final box = e.renderObject as RenderBox?;
    if (box == null || !box.hasSize) continue;
    final dy = box.localToGlobal(Offset.zero).dy;
    if (best == null || dy < best.$1) best = (dy, label);
  }
  return best;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final s = AppState.I;
    await s.loadDemo();
    // Round 1 is played so the match screens have a real result to draw.
    s.seasonStart =
        DateTime.now().subtract(const Duration(days: AppState.prepDays + 1));
    s.currentRound = 1;
    s.results.clear();
    s.lastPlayedDay = null;
    s.fillLineupByPosition();
    s.syncToNow();
    // Watching the round clears the lineup lock, so the page still scrolls.
    s.markMatchWatched();
    s.fillLineupByPosition();
  });

  final screens = <String, Widget>{
    'home': const HomeScreen(),
    'team': const TeamScreen(),
    'squad': const SquadScreen(),
    'formation': const FormationScreen(),
    'game_plan': const GamePlanScreen(),
    'detailed_tactics': const DetailedTacticsScreen(),
    'specialists': const SpecialistsScreen(),
    'training': const TrainingScreen(),
    'matches': const MatchesScreen(),
    'friendlies': const FriendliesScreen(),
    'league': const LeagueScreen(),
    'league_tabs': const LeagueTabsScreen(),
    'cup': const CupScreen(),
    'market': const MarketScreen(),
    'offers': const OffersScreen(),
    'my_transfers': const MyTransfersScreen(),
    'scout': const ScoutScreen(),
    'scouting': const ScoutingScreen(),
    'coach_tools': const CoachToolsScreen(),
    'board': const BoardScreen(),
    'club_log': const ClubLogScreen(),
    'stadium': const StadiumScreen(),
    'sponsors': const SponsorsScreen(),
    'store': const StoreScreen(),
    'missions': const MissionsScreen(),
    'messages': const MessagesScreen(),
    'notifications': const NotificationsScreen(),
    'league_chat': const LeagueChatScreen(),
    'league_news': const LeagueNewsScreen(),
    'records': const RecordsScreen(),
    'season_xi': const SeasonXiScreen(),
    'managers': const ManagersScreen(),
    'numbers': const SeasonNumbersScreen(),
    'club_value': const ClubValueScreen(),
    'competitiveness': const CompetitivenessScreen(),
    'development': const DevelopmentScreen(),
    'finance': const FinanceScreen(),
    'squad_size': const SquadSizeScreen(),
    'profile': const ProfileScreen(),
    'settings': const SettingsScreen(),
    'login': const LoginScreen(),
    'club_pick': const ClubPickScreen(),
  };

  // The match screens need a match, so they are built inside the test body
  // from the demo season loaded in setUpAll.
  _fixture() {
    final s = AppState.I;
    expect(s.schedule, isNotEmpty, reason: 'the demo season did not load');
    return s.myFixture ?? s.schedule.first;
  }

  final matchScreens = <String, Widget Function()>{
    'match_studio': () => MatchStudioScreen(fixture: _fixture()),
    'match_view': () {
      // A played match, so the page draws a real report instead of its
      // "no events yet" placeholder.
      final s = AppState.I;
      final f = s.schedule.firstWhere((x) => s.results.containsKey(x.id));
      return MatchViewScreen(fixture: f, result: s.results[f.id]!);
    },
    'match_result': () => MatchResultScreen(fixture: _fixture()),
    'match_stats': () => MatchStatsScreen(fixture: _fixture()),
    'live_match': () => LiveMatchScreen(fixture: _fixture()),
  };

  void check(String name, Widget Function() build) {
    testWidgets('$name: text is at least 15px and the header scrolls',
        (t) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);

      final details = <FlutterErrorDetails>[];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = details.add;
      try {
        await t.pumpWidget(
            _wrap(KeyedSubtree(key: ValueKey('rules-$name'), child: build())));
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 120));
        }

        final sizes = _fontSizes(t);
        expect(sizes, isNotEmpty, reason: '$name painted no text');
        expect(sizes.first, greaterThanOrEqualTo(15.0),
            reason:
                '$name paints text at ${sizes.first}px, below the 15px rule');

        final before = _topText(t);
        expect(before, isNotNull, reason: '$name painted no words');
        final handle = find.text(before!.$2).first;
        await t.drag(handle, const Offset(0, -160));
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 120));
        }
        final after = _topText(t);
        final moved = after == null ||
            after.$2 != before!.$2 ||
            after.$1 < before.$1 - 1;
        expect(moved, isTrue,
            reason:
                '$name keeps its top ("${before!.$2}") fixed instead of scrolling');
      } finally {
        FlutterError.onError = prevOnError;
      }
      if (details.isNotEmpty) {
        final lines = details.first.toString().split('\n');
        // ignore: avoid_print
        print('DETAIL $name :: ' +
            lines
                .where((l) =>
                    l.contains('creator:') ||
                    l.contains('error-causing') ||
                    l.contains('.dart:'))
                .take(4)
                .join(' | '));
      }
      expect(details, isEmpty,
          reason: '$name threw while laying out: '
              '${details.isEmpty ? '' : details.first.exceptionAsString()}');
      final err = t.takeException();
      if (err != null) {
        // ignore: avoid_print
        print('SCREEN_ERR $name :: $err');
      }
      expect(err, isNull);
    });
  }

  for (final e in screens.entries) {
    check(e.key, () => e.value);
  }
  for (final e in matchScreens.entries) {
    check(e.key, e.value);
  }
}
