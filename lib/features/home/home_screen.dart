import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/app_menu.dart';
import '../../widgets/ui.dart';
import '../matches/live_match_screen.dart';
import '../matches/matches_screen.dart';
import '../team/formation_screen.dart';
import '../team/training_screen.dart';
import '../extra/more_screens.dart';
import '../extra/missions_screen.dart';
import '../extra/messages_screen.dart';
import '../extra/store_screen.dart';
import '../market/market_screen.dart';
import '../league/league_tabs.dart';

/// The manager's home: the match on top over the stadium, the round's four
/// actions under it, and the table with the nearest missions on the side.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _left = ScrollController();
  final _right = ScrollController();

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    final wide = MediaQuery.sizeOf(context).height >= 500;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _topBar(context, s),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: _fade(ListView(
                        controller: _left,
                        padding: const EdgeInsets.fromLTRB(12, 10, 6, 24),
                        children: [
                          _hero(context, s, club, wide),
                          const SizedBox(height: 10),
                          _actionCards(context, s, club, wide),
                        ],
                      )),
                    ),
                    Expanded(
                      flex: 5,
                      child: _fade(ListView(
                        controller: _right,
                        padding: const EdgeInsets.fromLTRB(6, 10, 12, 24),
                        children: [
                          _tableCard(context, s, club),
                          const SizedBox(height: 10),
                          _missionsCard(context, s),
                        ],
                      )),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fade(Widget child) => ShaderMask(
        shaderCallback: (rect) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0.0, 0.94, 1.0],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: child,
      );

  // ------------------------------------------------------------- top bar

  Widget _topBar(BuildContext context, AppState s) {
    final gaps = (11 - s.startingXI.length).clamp(0, 11);
    final notices = s.claimableRewards + (s.readyTrainingCount > 0 ? 1 : 0);
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: C.topBar,
      child: Row(
        children: [
          const MenuButton(current: 'home'),
          Expanded(child: Center(child: MoneyPill(amount: s.budget))),
          IconChip(
            asset: 'assets/img/3d/video_game.png',
            icon: Icons.play_circle_fill,
            color: const Color(0xFF1396E6),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LiveMatchScreen()),
            ),
          ),
          const SizedBox(width: 10),
          IconChip(
            asset: 'assets/img/3d/briefcase.png',
            icon: Icons.work,
            color: const Color(0xFFFFDA32),
            count: gaps,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FormationScreen()),
            ),
          ),
          const SizedBox(width: 10),
          IconChip(
            asset: 'assets/img/3d/bell.png',
            icon: Icons.notifications,
            color: const Color(0xFFFFDA32),
            count: notices,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MessagesScreen()),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- hero

  Widget _hero(BuildContext context, AppState s, Club club, bool wide) {
    final f = s.myFixture;
    final left = s.untilKickoff;
    final home = f == null ? null : s.clubById(f.homeId);
    final away = f == null ? null : s.clubById(f.awayId);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/img/stadium_blur.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(12, wide ? 16 : 10, 12, wide ? 16 : 10),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66031B33), Color(0x8C031B33)],
            ),
          ),
          child: f == null
              ? Center(
                  child: Text(S.t('مفيش ماتش مجدول ليك في الجولة دي',
                      'No fixture for you in this round'),
                      style: ts(size: 16, weight: FontWeight.w700, color: Colors.white)),
                )
              : Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: Text(S.t('الجولة ${f.round}', 'Matchday ${f.round}'),
                                style: ts(
                                    size: 16,
                                    weight: FontWeight.w800,
                                    color: Colors.white)),
                          ),
                        ),
                        Row(
                          children: [
                            const Icon(Icons.schedule, size: 15, color: Color(0xFFFFDA32)),
                            const SizedBox(width: 5),
                            Text(
                              left.isNegative
                                  ? S.t('بدأت', 'Kicked off')
                                  : _clock(left),
                              style: numStyle(
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: wide ? 14 : 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _side(s, home, wide)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: wide ? 10 : 4),
                          child: Column(
                            children: [
                              Text('VS',
                                  style: ts(
                                      size: wide ? 24 : 18,
                                      weight: FontWeight.w900,
                                      color: Colors.white)),
                              if (wide) ...[
                                const SizedBox(height: 6),
                                _rating(home, big: true),
                              ],
                            ],
                          ),
                        ),
                        Expanded(child: _side(s, away, wide)),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _side(AppState s, Club? c, bool wide) {
    final mine = c != null && c.id == s.club?.id;
    return Column(
      children: [
        ClubBadge(club: c, size: wide ? 72 : 56),
        const SizedBox(height: 6),
        Text(c?.name(s.arabic) ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(size: wide ? 17 : 15, weight: FontWeight.w800, color: Colors.white)),
        Text(mine ? S.t('أنت', 'You') : S.t('مدير آلي', 'CPU manager'),
            maxLines: 1,
            style: ts(size: 15, weight: FontWeight.w400, color: const Color(0xFFCFE4FF))),
        if (wide) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _rating(c),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      S.t('جمهور ${(s.baseCapacity / 1000).round()} ألف',
                          '${(s.baseCapacity / 1000).round()}k fans'),
                      maxLines: 1,
                      style: ts(size: 15, weight: FontWeight.w400, color: const Color(0xFFCFE4FF))),
                  Text(egpShort(s.budget),
                      maxLines: 1,
                      style: numStyle(
                          size: 15, weight: FontWeight.w700, color: const Color(0xFFFFDA32))),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _rating(Club? c, {bool big = false}) {
    final v = c?.rating ?? 0;
    final size = big ? 48.0 : 34.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xCC052239),
        border: Border.all(color: const Color(0xFFFFDA32), width: big ? 2 : 1.4),
      ),
      child: Text(v == 0 ? '—' : v.toStringAsFixed(0),
          style: numStyle(
              size: big ? 20 : 15,
              weight: FontWeight.w800,
              color: const Color(0xFFFFDA32))),
    );
  }

  String _clock(Duration d) {
    final days = d.inDays;
    final hours = d.inHours % 24;
    final mins = d.inMinutes % 60;
    if (days > 0) return S.t('بعد $days يوم و$hours ساعة', 'in $days d $hours h');
    if (hours > 0) return S.t('بعد $hours ساعة و$mins دقيقة', 'in $hours h $mins m');
    return S.t('بعد $mins دقيقة', 'in $mins m');
  }

  // --------------------------------------------------------- action cards

  Widget _actionCards(BuildContext context, AppState s, Club club, bool wide) {
    final gaps = (11 - s.startingXI.length).clamp(0, 11);
    final listed = s.myAsks.length;
    final done = s.missions.where((m) => m.claimed).length;
    final cards = [
      _action(
        context,
        color: const Color(0xFF1396E6),
        icon3d: 'assets/img/3d/clipboard.png',
        title: S.t('المهام', 'Missions'),
        state: S.t('$done من ${s.missions.length} خلصوا',
            '$done of ${s.missions.length} done'),
        badge: s.claimableRewards,
        button: S.t('افتح', 'Open'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MissionsScreen()),
        ),
      ),
      _action(
        context,
        color: C.green,
        icon3d: 'assets/img/3d/soccer_ball.png',
        title: S.t('الاستعداد للمباراة', 'Match preparation'),
        state: gaps > 0
            ? S.t('ناقص $gaps لاعب', '$gaps short')
            : S.t('التشكيلة كاملة', 'Eleven set'),
        badge: gaps,
        button: S.t('تحضير', 'Prepare'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FormationScreen()),
        ),
      ),
      _action(
        context,
        color: const Color(0xFFFFDA32),
        icon3d: 'assets/img/3d/money_bag.png',
        title: S.t('تسجيل وانتقالات', 'Transfers'),
        state: S.t('$listed من 4 في القايمة', '$listed of 4 listed'),
        badge: listed,
        dark: true,
        button: S.t('افتح', 'Open'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TransfersScreen()),
        ),
      ),
      _action(
        context,
        color: const Color(0xFFC9A227),
        icon3d: 'assets/img/3d/chart_increasing.png',
        title: S.t('ترقية', 'Upgrade'),
        state: S.t('التدريب · الاستاد · المتجر', 'Training · stadium · store'),
        badge: 0,
        dark: true,
        button: S.t('افتح', 'Open'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StoreScreen()),
        ),
      ),
    ];

    if (wide) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final c in cards) SizedBox(width: w, child: c)],
        );
      },
    );
  }

  Widget _action(
    BuildContext context, {
    required Color color,
    required String icon3d,
    required String title,
    required String state,
    required int badge,
    required String button,
    required VoidCallback onTap,
    bool dark = false,
  }) {
    final fg = dark ? const Color(0xFF043B6E) : Colors.white;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(icon3d,
                      width: 40,
                      height: 40,
                      filterQuality: FilterQuality.high),
                  const Spacer(),
                  if (badge > 0)
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      height: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: dark ? const Color(0xFF043B6E) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('$badge',
                          style: numStyle(
                              size: 15,
                              weight: FontWeight.w800,
                              color: dark ? Colors.white : color)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 16, weight: FontWeight.w800, color: fg)),
              Text(state,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                      size: 15,
                      weight: FontWeight.w400,
                      color: dark ? const Color(0xCC043B6E) : const Color(0xE6FFFFFF))),
              const SizedBox(height: 8),
              Container(
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF043B6E) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(button,
                    style: ts(
                        size: 15,
                        weight: FontWeight.w800,
                        color: dark ? Colors.white : color)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ the table

  Widget _tableCard(BuildContext context, AppState s, Club club) {
    final t = s.table;
    if (t.isEmpty) return const SizedBox.shrink();
    final me = s.rankOf(club.id);
    var from = (me - 2).clamp(0, (t.length - 3).clamp(0, t.length));
    final shown = t.sublist(from, (from + 3).clamp(0, t.length));
    return CardBox(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(S.t('الترتيب', 'The table'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 17, weight: FontWeight.w800)),
              ),
              Text(S.t('الجولة ${s.currentRound}', 'Matchday ${s.currentRound}'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < shown.length; i++)
            _tableRow(context, s, rank: from + i + 1, row: shown[i], mine: shown[i].clubId == club.id),
          const SizedBox(height: 2),
          InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LeagueTabsScreen()),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(S.t('الجدول كامل', 'The full table'),
                  style: ts(size: 15, weight: FontWeight.w800, color: C.tabActive)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableRow(BuildContext context, AppState s,
      {required int rank, required LeagueRow row, required bool mine}) {
    final c = s.clubById(row.clubId);
    final medal = switch (rank) {
      1 => const Color(0xFFD9B45B),
      2 => const Color(0xFFBFC5CC),
      3 => const Color(0xFFC58A5A),
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      margin: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: mine ? C.selected : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medal ?? C.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: medal ?? C.line),
            ),
            child: Text('$rank',
                style: numStyle(
                    size: 15,
                    weight: FontWeight.w800,
                    color: medal == null ? C.muted : Colors.white)),
          ),
          const SizedBox(width: 7),
          ClubBadge(club: c, size: 22),
          const SizedBox(width: 7),
          Expanded(
            child: Text(c?.name(s.arabic) ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 15, weight: FontWeight.w700)),
          ),
          Text('${row.points}', style: numStyle(size: 15, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- missions

  Widget _missionsCard(BuildContext context, AppState s) {
    final open = s.missions.where((m) => !m.claimed).take(3).toList();
    return CardBox(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF1396E6),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.flag, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(S.t('مهام أقرب', 'Closest missions'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 16, weight: FontWeight.w800)),
              ),
              if (s.claimableRewards > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: C.green,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text('${s.claimableRewards}',
                      style: numStyle(size: 15, weight: FontWeight.w800, color: Colors.white)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (open.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(S.t('كل المهام خلصت', 'All missions done'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ),
          for (final m in open)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.arabic ? m.def.titleAr : m.def.titleEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(size: 15, weight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(egpShort(m.def.reward),
                      style: numStyle(size: 15, weight: FontWeight.w800, color: C.badgeText)),
                ],
              ),
            ),
          const SizedBox(height: 4),
          GoldButton(
            label: S.t('المهام', 'Missions'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MissionsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
