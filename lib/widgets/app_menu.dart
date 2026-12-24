import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/l10n.dart';
import '../core/fmt.dart';
import '../data/app_state.dart';
import 'common.dart';
import 'ui.dart';
import '../features/team/squad_screen.dart';
import '../features/team/formation_screen.dart';
import '../features/team/team_screen.dart';
import '../features/team/game_plan_screen.dart';
import '../features/team/detailed_tactics_screen.dart';
import '../features/team/specialists_screen.dart';
import '../features/team/training_screen.dart';
import '../features/extra/coach_tools_screen.dart';
import '../features/extra/scouting_screen.dart';
import '../features/matches/friendlies_screen.dart';
import '../features/market/scout_screen.dart';
import '../features/market/market_screen.dart';
import '../features/extra/extra_screens.dart';
import '../features/extra/league_news_screen.dart';
import '../features/matches/matches_screen.dart';
import '../features/matches/live_match_screen.dart';
import '../features/matches/match_result_screen.dart';
import '../features/extra/more_screens.dart';
import '../features/extra/club_log_screen.dart';
import '../features/extra/sponsors_screen.dart';
import '../features/market/offers_screen.dart';
import '../features/extra/my_transfers_screen.dart';
import '../features/extra/store_screen.dart';
import '../features/extra/messages_screen.dart';
import '../features/stats/league_tabs.dart';
import '../features/extra/cup_screen.dart';
import '../features/extra/board_screen.dart';
import '../features/extra/missions_screen.dart';
import '../features/extra/league_chat_screen.dart';
import '../features/extra/records_screen.dart';
import '../features/extra/season_xi_screen.dart';
import '../features/settings/settings_screen.dart';

class MenuEntry {
  final String id;
  final IconData icon;
  final String ar;
  final String en;
  final Widget Function() build;
  const MenuEntry(this.id, this.icon, this.ar, this.en, this.build);
}

class MenuSection {
  final String ar;
  final String en;
  final List<MenuEntry> items;
  const MenuSection(this.ar, this.en, this.items);
}

List<MenuSection> menuSections() => [
      MenuSection('الفريق', 'Team', [
        MenuEntry('squad', Icons.groups_outlined, 'التشكيلة', 'Line-up',
            () => const SquadScreen()),
        MenuEntry('formation', Icons.dashboard_customize_outlined,
            'التشكيل الأساسي', 'Formation', () => const FormationScreen()),
        MenuEntry('team', Icons.shield_outlined, 'فريقي', 'My club',
            () => const TeamScreen()),
      ]),
      MenuSection('التكتيك', 'Tactics', [
        MenuEntry('plan', Icons.sports_soccer, 'خطة اللعب', 'Game plan',
            () => const GamePlanScreen()),
        MenuEntry('details', Icons.tune, 'التعديلات التفصيلية', 'Detailed tactics',
            () => const DetailedTacticsScreen()),
        MenuEntry('specialists', Icons.star_outline, 'المتخصصين', 'Specialists',
            () => const SpecialistsScreen()),
      ]),
      MenuSection('تحضير الماتش', 'Match prep', [
        MenuEntry('camp', Icons.holiday_village_outlined, 'المعسكر', 'Training camp',
            () => const CoachToolsScreen(focus: 'camp')),
        MenuEntry('protection', Icons.shield_moon_outlined, 'التدريب السري',
            'Secret training', () => const ScoutingScreen(focus: 'protection')),
        MenuEntry('analyst', Icons.insights_outlined, 'محلل الأداء',
            'Performance analyst', () => const ScoutingScreen(focus: 'analyst')),
        MenuEntry('friendlies', Icons.handshake_outlined, 'الوديات', 'Friendlies',
            () => const FriendliesScreen()),
      ]),
      MenuSection('الطاقم', 'Staff', [
        MenuEntry('scout', Icons.travel_explore, 'السكاوت', 'Scout',
            () => const ScoutScreen()),
        MenuEntry('doctor', Icons.medical_services_outlined, 'الطبيب', 'Doctor',
            () => const CoachToolsScreen(focus: 'doctor')),
        MenuEntry('lawyer', Icons.gavel_outlined, 'المحامي', 'Lawyer',
            () => const CoachToolsScreen(focus: 'lawyer')),
      ]),
      MenuSection('الترقيات', 'Upgrades', [
        MenuEntry('market', Icons.storefront_outlined, 'السوق', 'Transfer market',
            () => const MarketScreen()),
        MenuEntry('training', Icons.fitness_center, 'التدريب', 'Training',
            () => const TrainingScreen()),
        MenuEntry('stadium', Icons.stadium_outlined, 'الاستاد', 'Stadium',
            () => const StadiumScreen()),
        MenuEntry('store', Icons.shopping_bag_outlined, 'المتجر', 'Store',
            () => const StoreScreen()),
      ]),
      MenuSection('النتايج', 'Results', [
        MenuEntry('matches', Icons.calendar_month_outlined, 'النتايج', 'Results',
            () => const MatchesScreen()),
        MenuEntry('result', Icons.scoreboard_outlined, 'لوحة النتيجة', 'Scoreboard',
            () => const MatchResultScreen()),
        MenuEntry('live', Icons.play_circle_outline, 'الماتش المباشر', 'Live match',
            () => const LiveMatchScreen()),
        MenuEntry('transfers', Icons.swap_horiz, 'الانتقالات', 'Transfers',
            () => const TransfersScreen()),
      ]),
      MenuSection('النادي', 'Club', [
        MenuEntry('board', Icons.gavel_outlined, 'البورد', 'The board',
            () => const BoardScreen()),
        MenuEntry('journal', Icons.newspaper_outlined, 'الجورنال', 'The paper',
            () => const LeagueNewsScreen()),
        MenuEntry('finance', Icons.account_balance_wallet_outlined, 'المالية',
            'Finances', () => const FinanceScreen()),
        MenuEntry('sponsors', Icons.handshake, 'الرعاة', 'Sponsors',
            () => const SponsorsScreen()),
        MenuEntry('offers', Icons.swap_vert, 'العروض', 'Offers',
            () => const OffersScreen()),
        MenuEntry('clublog', Icons.history, 'سجل النادي', 'Club log',
            () => const ClubLogScreen()),
        MenuEntry('mytransfers', Icons.swap_horiz, 'انتقالاتي', 'My transfers',
            () => const MyTransfersScreen()),
      ]),
    ];

List<MenuEntry> menuFooter() => [
      MenuEntry('home', Icons.home_outlined, 'الرئيسية', 'Home',
          () => const SizedBox.shrink()),
      MenuEntry('league', Icons.leaderboard_outlined, 'الإحصائيات', 'Statistics',
          () => const LeagueTabsScreen()),
      MenuEntry('records', Icons.emoji_events_outlined, 'الأرقام القياسية',
          'Records', () => const RecordsScreen()),
      MenuEntry('seasonxi', Icons.grid_view_outlined, 'لاعيبة الموسم', 'Season XI',
          () => const SeasonXiScreen()),
      MenuEntry('cup', Icons.emoji_events_outlined, 'الكأس', 'Cup',
          () => const CupScreen()),
      MenuEntry('missions', Icons.flag_outlined, 'المهام', 'Missions',
          () => const MissionsScreen()),
      MenuEntry('messages', Icons.forum_outlined, 'الرسايل', 'Messages',
          () => const MessagesScreen()),
      MenuEntry('leaguechat', Icons.forum, 'شات الدوري', 'League chat',
          () => const LeagueChatScreen()),
      MenuEntry('settings', Icons.settings_outlined, 'الإعدادات', 'Settings',
          () => const SettingsScreen()),
    ];

/// True once a manager is signed in and has a club: before that there is no
/// game to navigate, so the menu is not offered at all.
bool menuAvailable() {
  final s = AppState.I;
  return s.user != null && s.club != null;
}

class MenuButton extends StatelessWidget {
  final String? current;
  const MenuButton({super.key, this.current});

  @override
  Widget build(BuildContext context) {
    if (!menuAvailable()) return const SizedBox(width: 40, height: 40);
    return Material(
      color: C.surface2.withValues(alpha: 0.75),
      shape: const CircleBorder(side: BorderSide(color: C.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => openAppMenu(context, current: current),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.menu, size: 20, color: C.cream),
        ),
      ),
    );
  }
}

/// Opens the menu over whatever screen is showing.
Future<void> openAppMenu(BuildContext context, {String? current}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: S.t('القائمة', 'Menu'),
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => const SizedBox.shrink(),
    transitionBuilder: (ctx, anim, __, ___) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      final rtl = Directionality.of(ctx) == TextDirection.rtl;
      return Align(
        alignment: rtl ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionalTranslation(
          translation: Offset(rtl ? 1 - curved.value : -(1 - curved.value), 0),
          child: AppMenuPanel(current: current),
        ),
      );
    },
  );
}

class AppMenuPanel extends StatelessWidget {
  final String? current;
  const AppMenuPanel({super.key, this.current});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final width = MediaQuery.sizeOf(context).width;
    final panel = (width * 0.62).clamp(280.0, 360.0);
    return Material(
      color: C.bg,
      child: Container(
        width: panel,
        height: double.infinity,
        decoration: const BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: C.barBorder)),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _head(context, s),
              Expanded(
                child: ShaderMask(
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [C.cream, C.cream, Colors.transparent],
                    stops: [0.0, 0.94, 1.0],
                  ).createShader(rect),
                  blendMode: BlendMode.dstIn,
                  child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 26),
                  children: [
                    for (final sec in menuSections()) _section(context, sec),
                    _section(
                        context,
                        MenuSection('برّه القائمة', 'Outside the menu',
                            menuFooter())),
                  ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _head(BuildContext context, AppState s) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.barBorder)),
      ),
      child: Row(
        children: [
          ClubBadge(club: s.club, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.club?.name(s.arabic) ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 17, weight: FontWeight.w700)),
                Text(egpShort(s.budget),
                    maxLines: 1,
                    style: numStyle(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
              ],
            ),
          ),
          RoundIconButton(
            icon: Icons.close,
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, MenuSection sec) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 3),
          child: Row(
            children: [
              Text(S.t(sec.ar, sec.en),
                  style: kickerStyle(size: 15, color: C.accentSoft)),
              const SizedBox(width: 8),
              const Expanded(child: Divider(color: C.rowDivider, height: 1)),
            ],
          ),
        ),
        for (final it in sec.items) _item(context, it),
      ],
    );
  }

  Widget _item(BuildContext context, MenuEntry it) {
    final on = current == it.id;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _go(context, it),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: on ? C.selected : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: on ? C.badgeBorder : Colors.transparent),
        ),
        child: Row(
          children: [
            Icon(it.icon, size: 19, color: on ? C.accentSoft : C.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(S.t(it.ar, it.en),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                      size: 16,
                      weight: on ? FontWeight.w700 : FontWeight.w500,
                      color: on ? C.cream : C.cream)),
            ),
          ],
        ),
      ),
    );
  }

  void _go(BuildContext context, MenuEntry it) {
    final nav = Navigator.of(context);
    nav.pop();
    if (current == it.id) return;
    if (it.id == 'home') {
      nav.popUntil((r) => r.isFirst);
      return;
    }
    nav.push(MaterialPageRoute(builder: (_) => it.build()));
  }
}
