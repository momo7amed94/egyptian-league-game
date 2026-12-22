import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../extra/missions_screen.dart';
import '../extra/extra_screens.dart';
import '../league/league_screen.dart';
import '../matches/matches_screen.dart';
import '../settings/settings_screen.dart';
import '../team/team_screen.dart';
import '../market/market_screen.dart';
import '../market/scout_screen.dart';
import '../team/formation_screen.dart';
import '../team/training_screen.dart';

/// The manager's home: one thing in charge (the next match), then the three
/// places a manager acts from. State only, no instructions.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    // A phone held sideways has no room for the round's matches as well.
    final tall = MediaQuery.sizeOf(context).height > 560;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _topBar(context, club),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The match is the page's centre of gravity.
                    Expanded(
                      flex: 6,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (s.roundAwaitingFirstOpen)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: CardBox(
                                child: Row(
                                  children: [
                                    const Icon(Icons.hourglass_bottom,
                                        size: 20, color: C.accentSoft),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        S.t('نتيجة الجولة لسه ماوصلتش',
                                            'The round result has not arrived'),
                                        style: ts(
                                            size: 15,
                                            weight: FontWeight.w400,
                                            color: C.cream),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          _hero(context, club),
                          const SizedBox(height: 14),
                          Expanded(
                            child: tall
                                ? _tableBlock(context, club, fill: true)
                                : SingleChildScrollView(
                                    child: _tableBlock(context, club),
                                  ),
                          ),
                        ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 12, 16, 16),
                        child: tall
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: _rightColumn(context, club, tall),
                              )
                            : ListView(
                                children: _rightColumn(context, club, tall),
                              ),
                      ),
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

  List<Widget> _rightColumn(BuildContext context, Club club, bool tall) {
    final s = AppState.I;
    return [
                          _action(
                            context,
                            icon: Icons.groups_outlined,
                            title: S.t('التشكيلة', 'Line-up'),
                            state: s.startingXI.length < 11
                                ? S.t('ناقصة ${11 - s.startingXI.length} لاعب',
                                    '${11 - s.startingXI.length} short')
                                : S.t('كاملة 11 لاعب', 'Eleven set'),
                            warn: s.startingXI.length < 11,
                            screen: const FormationScreen(),
                          ),
                          const SizedBox(height: 8),
                          _action(
                            context,
                            icon: Icons.fitness_center,
                            title: S.t('التدريب', 'Training'),
                            state: s.readyTrainingCount > 0
                                ? S.t('${s.readyTrainingCount} جلسة مستنية',
                                    '${s.readyTrainingCount} sessions ready')
                                : s.trainingBusy
                                    ? S.t('المدرب شغال', 'Coaches working')
                                    : S.t('المدرب جاهز', 'Coaches ready'),
                            warn: s.readyTrainingCount > 0,
                            screen: const TrainingScreen(),
                          ),
                          const SizedBox(height: 8),
                          _action(
                            context,
                            icon: Icons.swap_horiz,
                            title: S.t('السوق', 'Market'),
                            state: s.claimableRewards > 0
                                ? S.t('${s.claimableRewards} مكافأة مستنية',
                                    '${s.claimableRewards} rewards waiting')
                                : s.scoutReady
                                    ? S.t('تقرير السكاوت وصل', 'Scout report is in')
                                    : S.t('${s.clubs.length} نادي · ${_players(s)} لاعب',
                                        '${s.clubs.length} clubs · ${_players(s)} players'),
                            warn: s.claimableRewards > 0 || s.scoutReady,
                            screen: const MarketScreen(),
                          ),
                          const SizedBox(height: 14),
                          _statusBlock(club),
                          const SizedBox(height: 14),
                          if (tall)
                            Expanded(
                              child: SingleChildScrollView(
                                child: _resultsBlock(context),
                              ),
                            ),
                          if (s.seasonOver) ...[
                            const SizedBox(height: 14),
                            CardBox(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(S.t('الموسم خلص', 'Season over'),
                                      style: ts(size: 18, weight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(
                                      S.t('مركزك ${s.rankOf(club.id)} من ${s.clubs.length}',
                                          'You finished ${s.rankOf(club.id)} of ${s.clubs.length}'),
                                      style: ts(
                                          size: 15,
                                          weight: FontWeight.w400,
                                          color: C.muted)),
                                  const SizedBox(height: 10),
                                  GoldButton(
                                    label: S.t('ابدأ موسم جديد', 'Start a new season'),
                                    onTap: () => s.startNewSeason(),
                                  ),
                                ],
                              ),
                            ),
                          ],
    ];
  }

  int _players(AppState s) =>
      s.clubs.fold<int>(0, (n, c) => n + c.players.length);

  // ------------------------------------------------------------- top bar

  Widget _topBar(BuildContext context, Club club) {
    final s = AppState.I;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.barBorder)),
      ),
      child: Row(
        children: [
          ClubBadge(club: club, size: 32),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: C.surface2,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.payments_outlined, size: 16, color: C.accentSoft),
                const SizedBox(width: 6),
                Text(
                  _money(s.budget),
                  style: numStyle(size: 15, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Spacer(),
          _iconButton(
            Icons.storefront_outlined,
            S.t('السوق', 'Market'),
            () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MarketScreen()),
            ),
          ),
          _iconButton(
            Icons.notifications_none,
            S.t('الإشعارات', 'Alerts'),
            () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MissionsScreen()),
            ),
            badge: s.claimableRewards > 0,
          ),
          _iconButton(
            Icons.travel_explore,
            S.t('السكاوت', 'Scout'),
            () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ScoutScreen()),
            ),
          ),
          _iconButton(
            Icons.menu,
            S.t('القائمة', 'Menu'),
            () => _menu(context),
          ),
        ],
      ),
    );
  }

  Widget _iconButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool badge = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, size: 22, color: C.cream),
              if (badge)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: C.accentSoft,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          Text(
            label,
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
        ],
        ),
      ),
    );
  }

  String _money(int v) {
    if (v >= 1000000) {
      final m = v / 1000000;
      return '${m == m.roundToDouble() ? m.round() : m.toStringAsFixed(1)} مليون';
    }
    if (v >= 1000) return '${(v / 1000).round()} ألف';
    return '$v';
  }

  void _menu(BuildContext context) {
    final s = AppState.I;
    final items = <(IconData, String, String, Widget)>[
      (Icons.sports_soccer, 'الماتشات', 'Matches', const MatchesScreen()),
      (Icons.groups, 'الفريق', 'Team', const TeamScreen()),
      (Icons.dashboard_customize, 'التشكيل', 'Line-up', const FormationScreen()),
      (Icons.fitness_center, 'التدريب', 'Training', const TrainingScreen()),
      (Icons.leaderboard, 'الدوري', 'League', const LeagueScreen()),
      (Icons.storefront, 'السوق', 'Market', const MarketScreen()),
      (Icons.travel_explore, 'السكاوت', 'Scout', const ScoutScreen()),
      (Icons.emoji_events, 'المهام', 'Missions', const MissionsScreen()),
      (Icons.newspaper, 'الأخبار', 'News', const NewsScreen()),
      (Icons.account_balance_wallet, 'المالية', 'Finance', const FinanceScreen()),
      (Icons.stadium, 'الاستاد', 'Stadium', const StadiumScreen()),
      (Icons.settings, 'الإعدادات', 'Settings', const SettingsScreen()),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    ClubBadge(club: s.club, size: 34),
                    const SizedBox(width: 8),
                    Text(
                      s.club?.name(s.arabic) ?? '',
                      style: ts(size: 17, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              for (final it in items)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => it.$4),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(it.$1, size: 20, color: C.accentSoft),
                        const SizedBox(width: 12),
                        Text(
                          S.t(it.$2, it.$3),
                          style: ts(size: 16, weight: FontWeight.w600),
                        ),
                        const Spacer(),
                        const Icon(Icons.chevron_left, size: 20, color: C.faint),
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

  // ---------------------------------------------------------------- hero

  Widget _hero(BuildContext context, Club club) {
    final s = AppState.I;
    final f = s.myFixture;
    final ar = s.arabic;
    if (f == null) {
      return CardBox(
        child: EmptyNote(
          text: S.t('مفيش ماتش مجدول ليك في الجولة دي',
              'No fixture for you in this round'),
        ),
      );
    }
    final home = s.clubById(f.homeId);
    final away = s.clubById(f.awayId);
    final left = s.nextKickoff.difference(DateTime.now());

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.accentDeep),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [C.bgTop, C.surface],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                S.t('الجولة ${f.round}', 'Matchday ${f.round}'),
                style: ts(size: 16, weight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                left.isNegative
                    ? S.t('بدأت', 'Kicked off')
                    : _clock(left),
                style: numStyle(size: 15, weight: FontWeight.w700, color: C.accentSoft),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _side(context, home, ar, s)),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Text('VS',
                    style: ts(size: 22, weight: FontWeight.w900, color: C.muted)),
              ),
              Expanded(child: _side(context, away, ar, s)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _side(BuildContext context, Club? c, bool ar, AppState s) {
    final mine = c != null && c.id == s.club?.id;
    final form = _form(s, c?.id);
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    return Column(
      children: [
        ClubBadge(club: c, size: wide ? 92 : 64),
        const SizedBox(height: 8),
        Text(
          c?.name(ar) ?? '',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ts(size: 16, weight: FontWeight.w700, height: 1.2),
        ),
        const SizedBox(height: 3),
        Text(
          mine ? S.t('أنت', 'You') : S.t('مدير آلي', 'CPU manager'),
          style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final r in form)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: r == 'W'
                      ? C.green.withValues(alpha: 0.25)
                      : r == 'L'
                          ? C.red.withValues(alpha: 0.25)
                          : C.surface2,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  r,
                  style: numStyle(
                    size: 15,
                    weight: FontWeight.w700,
                    color: r == 'W' ? C.green : (r == 'L' ? C.red : C.muted),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// The last five league results of a club, oldest first.
  List<String> _form(AppState s, int? clubId) {
    if (clubId == null) return const [];
    final rows = <(int, String)>[];
    for (final e in s.results.entries) {
      final r = e.value;
      if (r.homeId != clubId && r.awayId != clubId) continue;
      final mineHome = r.homeId == clubId;
      final mine = mineHome ? r.homeGoals : r.awayGoals;
      final theirs = mineHome ? r.awayGoals : r.homeGoals;
      rows.add((
        int.tryParse(e.key.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        mine > theirs ? 'W' : (mine < theirs ? 'L' : 'D'),
      ));
    }
    rows.sort((a, b) => a.$1.compareTo(b.$1));
    final out = rows.map((e) => e.$2).toList();
    return out.length <= 5 ? out : out.sublist(out.length - 5);
  }

  String _clock(Duration d) {
    final days = d.inDays;
    final hours = d.inHours % 24;
    final mins = d.inMinutes % 60;
    if (days > 0) {
      return S.t('بعد $days يوم و$hours ساعة', 'in $days d $hours h');
    }
    if (hours > 0) {
      return S.t('بعد $hours ساعة و$mins دقيقة', 'in $hours h $mins m');
    }
    return S.t('بعد $mins دقيقة', 'in $mins m');
  }

  // --------------------------------------------------------- action cards

  // ------------------------------------------------------- the table block

  Widget _tableBlock(BuildContext context, Club club, {bool fill = false}) {
    final s = AppState.I;
    final t = s.table;
    if (t.isEmpty) return const SizedBox.shrink();
    final me = s.rankOf(club.id);
    final from = (me - 3).clamp(0, t.length - 1);
    final to = (me + 2).clamp(0, t.length - 1);
    final rows = t.sublist(from, to + 1);

    return _block(
      fill: fill,
      title: S.t('الترتيب', 'The table'),
      trailing: S.t('الجولة ${s.currentRound}', 'Matchday ${s.currentRound}'),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
            child: Row(
              children: [
                const SizedBox(width: 26),
                const SizedBox(width: 24),
                const SizedBox(width: 8),
                const Spacer(),
                Text(S.t('لعب', 'P'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.faint)),
                const SizedBox(width: 14),
                Text(S.t('+/-', '+/-'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.faint)),
                const SizedBox(width: 14),
                Text(S.t('نقاط', 'Pts'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.faint)),
              ],
            ),
          ),
          for (var i = 0; i < rows.length; i++)
            if (fill)
              Expanded(
                child: _tableRow(
                  context,
                  rank: from + i + 1,
                  row: rows[i],
                  mine: rows[i].clubId == club.id,
                ),
              )
            else
              _tableRow(
                context,
                rank: from + i + 1,
                row: rows[i],
                mine: rows[i].clubId == club.id,
              ),
        ],
      ),
    );
  }

  Widget _tableRow(
    BuildContext context, {
    required int rank,
    required LeagueRow row,
    required bool mine,
  }) {
    final s = AppState.I;
    final c = s.clubById(row.clubId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: mine ? C.accentDeep.withValues(alpha: 0.6) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text('$rank',
                style: numStyle(size: 15, weight: FontWeight.w700, color: C.muted)),
          ),
          ClubBadge(club: c, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              c?.name(s.arabic) ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 16, weight: mine ? FontWeight.w700 : FontWeight.w600),
            ),
          ),
          Text('${row.played}',
              style: numStyle(size: 15, weight: FontWeight.w400, color: C.muted)),
          const SizedBox(width: 14),
          Text('${row.gd}',
              style: numStyle(size: 15, weight: FontWeight.w400, color: C.muted)),
          const SizedBox(width: 14),
          Text('${row.points}',
              style: numStyle(size: 16, weight: FontWeight.w700)),
        ],
      ),
    );
  }

  // ------------------------------------------------------ the squad status

  Widget _statusBlock(Club club) {
    final s = AppState.I;
    final hurt = club.players.where((p) => s.injured(p.id)).length;
    final banned = club.players.where((p) => s.suspended(p.id)).length;
    final tired = club.players.where((p) => s.fitnessPct(p.id) < 70).length;
    final fit = club.players.isEmpty
        ? 100
        : (club.players.map((p) => s.fitnessPct(p.id)).reduce((a, b) => a + b) /
                club.players.length)
            .round();

    return _block(
      title: S.t('حالة الفريق', 'Squad'),
      trailing: S.t('${club.players.length} لاعب', '${club.players.length} players'),
      child: Row(
        children: [
          _pill(S.t('مصاب', 'Injured'), '$hurt', hurt > 0),
          const SizedBox(width: 8),
          _pill(S.t('موقوف', 'Banned'), '$banned', banned > 0),
          const SizedBox(width: 8),
          _pill(S.t('مرهق', 'Tired'), '$tired', tired > 0),
          const SizedBox(width: 8),
          _pill(S.t('اللياقة', 'Fitness'), '$fit%', fit < 85),
        ],
      ),
    );
  }

  Widget _pill(String label, String value, bool warn) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: C.surface2.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: warn ? C.accent : C.line),
        ),
        child: Column(
          children: [
            Text(value,
                style: numStyle(
                  size: 17,
                  weight: FontWeight.w700,
                  color: warn ? C.accentSoft : C.cream,
                )),
            Text(label,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------- the round's results

  Widget _resultsBlock(BuildContext context) {
    final s = AppState.I;
    final round = s.currentRound > 1 ? s.currentRound - 1 : s.currentRound;
    final rows = s.schedule.where((f) => f.round == round).toList();
    final played = rows.where((f) => s.resultFor(f) != null).toList();
    final shown = played.isEmpty ? rows : played;
    if (shown.isEmpty) return const SizedBox.shrink();
    final ar = s.arabic;
    final mine = s.club;

    return _block(
      title: played.isEmpty
          ? S.t('ماتشات الجولة ${s.currentRound}', 'Matchday ${s.currentRound}')
          : S.t('نتايج الجولة $round', 'Matchday $round results'),
      trailing: played.isEmpty
          ? S.t('${shown.length} ماتشات', '${shown.length} matches')
          : S.t('${played.length} ماتشات', '${played.length} matches'),
      child: Column(
        children: [
          for (final f in shown)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.clubById(f.homeId)?.name(ar) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: ts(
                        size: 15,
                        weight: mine?.id == f.homeId
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      s.resultFor(f) == null
                          ? S.t('×', 'vs')
                          : '${s.resultFor(f)!.homeGoals} - ${s.resultFor(f)!.awayGoals}',
                      style: numStyle(size: 15, weight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      s.clubById(f.awayId)?.name(ar) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        size: 15,
                        weight: mine?.id == f.awayId
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _newsBlock() {
    final s = AppState.I;
    final ar = s.arabic;
    final items = <String>[];
    if (s.results.isNotEmpty) {
      final last = s.results.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      final r = last.last.value;
      final h = s.clubById(r.homeId)?.name(ar) ?? '';
      final a = s.clubById(r.awayId)?.name(ar) ?? '';
      items.add(S.t('آخر نتيجة: $h ${r.homeGoals} - ${r.awayGoals} $a',
          'Latest: $h ${r.homeGoals} - ${r.awayGoals} $a'));
    }
    final top = [...s.clubs]..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    if (top.isNotEmpty) {
      items.add(S.t('أقوى قايمة: ${top.first.name(ar)} · ${(top.first.rating ?? 0).toStringAsFixed(1)}',
          'Strongest squad: ${top.first.name(ar)} · ${(top.first.rating ?? 0).toStringAsFixed(1)}'));
    }
    final me = s.club;
    if (me != null) {
      final avg = me.players.isEmpty
          ? 0
          : (me.players.map((p) => p.rating ?? 0).reduce((a, b) => a + b) /
                  me.players.length)
              .round();
      items.add(S.t('قايمتك: ${me.players.length} لاعب · متوسط $avg',
          'Your squad: ${me.players.length} players · avg $avg'));
    }
    return _block(
      title: S.t('أخبار', 'News'),
      trailing: S.t('الجولة ${s.currentRound}', 'Matchday ${s.currentRound}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              child: Text(
                line,
                style: ts(size: 15, weight: FontWeight.w400, color: C.cream),
              ),
            ),
        ],
      ),
    );
  }

  Widget _block({
    required String title,
    required String trailing,
    required Widget child,
    bool fill = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: ts(size: 18, weight: FontWeight.w700)),
            const Spacer(),
            Text(trailing,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          ],
        ),
        const SizedBox(height: 8),
        if (fill)
          Expanded(
            child: CardBox(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              child: child,
            ),
          )
        else
          CardBox(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: child,
          ),
      ],
    );
  }

  Widget _action(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String state,
    required bool warn,
    required Widget screen,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => screen)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: MediaQuery.sizeOf(context).width >= 1100 ? 20 : 14,
        ),
        decoration: BoxDecoration(
          color: C.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: warn ? C.accent : C.line),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: C.accentDeep,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: C.accentSoft),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(size: 17, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    state,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                      size: 15,
                      weight: FontWeight.w400,
                      color: warn ? C.accentSoft : C.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, size: 20, color: C.faint),
          ],
        ),
      ),
    );
  }
}
