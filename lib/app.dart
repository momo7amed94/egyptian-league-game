import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme.dart';
import 'core/l10n.dart';
import 'data/app_state.dart';
import 'data/notifications.dart';
import 'data/media_store.dart';
import 'features/auth/login_screen.dart';
import 'features/onboarding/club_pick_screen.dart';
import 'features/shell/app_shell.dart';
import 'widgets/common.dart';
import 'features/profile/profile_screen.dart';
import 'features/extra/extra_screens.dart';
import 'features/extra/league_news_screen.dart';
import 'features/market/scout_screen.dart';
import 'features/team/training_screen.dart';
import 'features/extra/club_log_screen.dart';
import 'features/extra/cup_screen.dart';
import 'features/extra/missions_screen.dart';
import 'features/extra/more_screens.dart';
import 'features/market/offers_screen.dart';
import 'features/extra/my_transfers_screen.dart';
import 'features/extra/numbers_screens.dart';
import 'features/extra/managers_screen.dart';
import 'features/extra/scouting_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/team/formation_screen.dart';
import 'features/matches/match_view_screen.dart';
import 'features/team/player_screen.dart';
import 'features/team/tactics_screen.dart';
import 'features/team/game_plan_screen.dart';
import 'features/team/detailed_tactics_screen.dart';
import 'features/team/specialists_screen.dart';
import 'features/matches/match_result_screen.dart';
import 'features/matches/match_stats_screen.dart';
import 'features/matches/live_match_screen.dart';
import 'features/matches/match_studio_screen.dart';
import 'features/extra/sponsors_screen.dart';
import 'features/extra/board_screen.dart';
import 'features/extra/league_chat_screen.dart';
import 'features/extra/records_screen.dart';
import 'features/extra/season_xi_screen.dart';
import 'features/extra/store_screen.dart';
import 'features/extra/design_preview_screen.dart';
import 'features/extra/messages_screen.dart';
import 'features/extra/notifications_screen.dart';
import 'widgets/app_menu.dart';
import 'features/team/team_screen.dart';
import 'features/team/squad_screen.dart';
import 'features/extra/coach_tools_screen.dart';
import 'features/extra/scouting_screen.dart';
import 'features/matches/friendlies_screen.dart';
import 'features/home/home_screen.dart';
import 'features/matches/matches_screen.dart';
import 'features/league/league_screen.dart';
import 'features/stats/league_tabs.dart';
import 'features/market/market_screen.dart';
import 'main.dart' show demoMode;

class EgyptLeagueApp extends StatelessWidget {
  const EgyptLeagueApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          navigatorKey: appNavigatorKey,
          title: 'الدوري المصري',
          theme: buildTheme(),
          locale: s.arabic ? const Locale('ar') : const Locale('en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: s.arabic ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          // The language toggle rebuilds the whole tree: screens are const
          // widgets that read AppState directly, so without this key they keep
          // the old language even though the direction flips.
          home: KeyedSubtree(
            key: ValueKey('lang-${s.arabic ? 'ar' : 'en'}'),
            child: demoMode
              ? _NoticeRouter(child: _demoHome(s))
              : ListenableBuilder(
                  listenable: MediaStore.I,
                  builder: (context, _) {
                    if (s.user == null) return const LoginScreen();
                    if (s.league == null) return const LoadingScreen();
                    // Images ship inside the APK: no first-run download screen.
                    if (s.club == null) return const ClubPickScreen();
                    return const _NoticeRouter(child: AppShell());
                  },
                ),
          ),
        );
      },
    );
  }
}

Widget _demoHome(AppState s) {
  final screen = Uri.base.queryParameters['screen'] ?? 'home';
  s.demoScreen = screen;
  switch (screen) {
    case 'login':
      return const LoginScreen();
    case 'clubs':
      return const ClubPickScreen();
    case 'design':
      return const DesignPreviewScreen();
    case 'team':
      return const AppShell(initialTab: 2);
    case 'matches':
      return const AppShell(initialTab: 1);
    case 'formation':
      return const FormationScreen();
    case 'match':
      final played = s.schedule.where((f) => s.results.containsKey(f.id)).toList();
      if (played.isEmpty) return const SizedBox.shrink();
      final mine = played.where(
          (f) => s.club != null && (f.homeId == s.club!.id || f.awayId == s.club!.id));
      final pool = mine.isNotEmpty ? mine.toList() : played.toList();
      // Screenshot build: ?red=1 opens a match that really had a red card.
      final withRed = pool.where((f) =>
          (s.results[f.id]?.events ?? const [])
              .any((e) => e.type == 'red'));
      final f = withRed.isNotEmpty ? withRed.last : pool.last;
      return MatchViewScreen(fixture: f, result: s.results[f.id]!);
    case 'player':
      final c = s.club;
      if (c == null || c.players.isEmpty) return const SizedBox.shrink();
      final sorted = [...c.players]
        ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      return PlayerScreen(player: sorted.first);
    case 'tactics':
      return const TacticsScreen();
    case 'plan':
      return const GamePlanScreen();
    case 'details':
      return const DetailedTacticsScreen();
    case 'specialists':
      return const SpecialistsScreen();
    case 'result':
      return const MatchResultScreen();
    case 'stats':
      return const MatchStatsScreen();
    case 'clublog':
      return const ClubLogScreen();
    case 'studio':
      return const MatchStudioScreen();
    case 'live':
      return const LiveMatchScreen();
    case 'board':
      return const BoardScreen();
    case 'sponsors':
      return const SponsorsScreen();
    case 'store':
      return const StoreScreen();
    case 'squad':
      return const SquadScreen();
    case 'club':
      return const TeamScreen();
    case 'camp':
      return const CoachToolsScreen(focus: 'camp');
    case 'protection':
      return const ScoutingScreen(focus: 'protection');
    case 'analyst':
      return const ScoutingScreen(focus: 'analyst');
    case 'doctor':
      return const CoachToolsScreen(focus: 'doctor');
    case 'lawyer':
      return const CoachToolsScreen(focus: 'lawyer');
    case 'friendlies':
      return const FriendliesScreen();
    case 'messages':
      return const MessagesScreen();
    case 'notifications':
      return const NotificationsScreen();
    case 'menu':
      return const _MenuDemo();
    case 'matches':
      return const AppShell(initialTab: 1);
    case 'league':
      return const AppShell(initialTab: 3);
    case 'market':
      return const AppShell(initialTab: 4);
    case 'scout':
      return const ScoutScreen();
    case 'profile':
      return const ProfileScreen();
    case 'settings':
      return const SettingsScreen();
    case 'value':
      return const ClubValueScreen();
    case 'comp':
      return const CompetitivenessScreen();
    case 'sizes':
      return const SquadSizeScreen();
    case 'training':
      return const TrainingScreen();
    case 'finance':
      return const FinanceScreen();
    case 'news':
      return const NewsScreen();
    case 'journal':
      return const LeagueNewsScreen();
    case 'stadium':
      return const StadiumScreen();
    case 'scouting':
      return const ScoutingScreen();
    case 'transfers':
      return const TransfersScreen();
    case 'develop':
      return const DevelopmentScreen();
    case 'summary':
      return const SeasonSummaryScreen();
    case 'split':
      return const SplitStandingsScreen();
    case 'numbers':
      return const SeasonNumbersScreen();
    case 'leaguechat':
      return const LeagueChatScreen();
    case 'leaguetabs':
      return const LeagueTabsScreen();
    case 'records':
      return const RecordsScreen();
    case 'seasonxi':
      return const SeasonXiScreen();
    case 'managers':
      return const ManagersScreen();
    case 'scouting':
      return const ScoutingScreen();
    case 'rollover':
      return const AppShell(initialTab: 3);
    case 'missions':
      return const MissionsScreen();
    case 'cup':
      return CupScreen(
          initialTab: int.tryParse(Uri.base.queryParameters['tab'] ?? '0') ?? 0);
    case 'offers':
      return const OffersScreen();
    case 'mytransfers':
      return const MyTransfersScreen();
    case 'home':
    default:
      return const AppShell(initialTab: 0);
  }
}

/// The navigator the notification router pushes on.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Opens the menu on top of the home screen, for the screen inventory.
class _MenuDemo extends StatefulWidget {
  const _MenuDemo();
  @override
  State<_MenuDemo> createState() => _MenuDemoState();
}

class _MenuDemoState extends State<_MenuDemo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) openAppMenu(context, current: 'home');
    });
  }

  @override
  Widget build(BuildContext context) => const AppShell();
}

/// The screen a tapped notification opens.
Widget? screenForRoute(String route) {
  switch (route) {
    case 'transfers':
      return const TransfersScreen();
    case 'formation':
      return const FormationScreen();
    case 'training':
      return const TrainingScreen();
    case 'market':
      return const AppShell(initialTab: 4);
    case 'stadium':
      return const StadiumScreen();
    case 'scouting':
      return const ScoutingScreen();
    case 'match':
      return const AppShell(initialTab: 1);
    case 'home':
      return const AppShell(initialTab: 0);
    case 'league':
      // A manager joined the league: the notice opens the managers list.
      return const ManagersScreen();
    case 'messages':
      return const MessagesScreen();
    case 'notifications':
      return const NotificationsScreen();
    default:
      return null;
  }
}

/// Opens whatever a notification asked for, on top of the running app.
class _NoticeRouter extends StatefulWidget {
  final Widget child;
  const _NoticeRouter({required this.child});
  @override
  State<_NoticeRouter> createState() => _NoticeRouterState();
}

class _NoticeRouterState extends State<_NoticeRouter> {
  @override
  void initState() {
    super.initState();
    Notifications.I.openRoute.addListener(_open);
    if (!demoMode) {
      AppState.I.startClock();
      AppState.I.startSessions();
      AppState.I.startMarketClock();
    }
  }

  void _open() {
    final route = Notifications.I.openRoute.value;
    if (route == null || route.isEmpty) return;
    Notifications.I.openRoute.value = null;
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;
    final screen = screenForRoute(route);
    if (screen != null) nav.push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  void dispose() {
    Notifications.I.openRoute.removeListener(_open);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/img/brand_official.jpg', height: 76, fit: BoxFit.contain),
              const SizedBox(height: 22),
              if (s.loadingLeague || s.loadError == null)
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: C.accent),
                ),
              const SizedBox(height: 16),
              Text(S.t('بنجهّز الدوري...', 'Loading the league...'),
                  style: ts(size: 16, weight: FontWeight.w400, color: C.muted)),
              if (s.loadError != null && !s.loadingLeague) ...[
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    S.t('مش قادر أوصل للسيرفر. هنجرب تاني.',
                        'Cannot reach the server. Retrying.'),
                    textAlign: TextAlign.center,
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 200,
                  child: GoldButton(
                    label: S.t('حاول تاني', 'Retry'),
                    onTap: () => s.loadLeague(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
