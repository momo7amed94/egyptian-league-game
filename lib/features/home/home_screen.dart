import 'package:egyptleague/data/positions.dart';
import '../../core/clock.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/app_menu.dart';
import '../../widgets/ui.dart' show MoneyPill;
import '../../widgets/art.dart';
import '../matches/live_match_screen.dart';
import '../team/formation_screen.dart';
import '../team/training_screen.dart';
import '../extra/more_screens.dart';
import '../extra/missions_screen.dart';
import '../extra/notifications_screen.dart';
import '../extra/cup_screen.dart';
import '../stats/league_tabs.dart';

/// The manager's home, built the way the reference screens are: a navy bar,
/// the two round buttons, the match card with a live countdown and the squad
/// bar, then the four cards and the table.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          // One page: the bar and both columns ride the same scroll, so a
          // landscape phone can put the whole home screen away.
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _topBar(context, s),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: Column(
                        children: [
                          Center(child: _matchCard(context, s, club, wide)),
                          const SizedBox(height: 12),
                          _fourCards(context, s, club),
                          const SizedBox(height: 12),
                          _lastResultCard(context, s, club),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          _missionsCard(context, s),
                          const SizedBox(height: 12),
                          _tableCard(context, s, club),
                          const SizedBox(height: 12),
                          _nextRoundCard(context, s, club),
                          const SizedBox(height: 12),
                          _quickStatsCard(context, s, club),
                          const SizedBox(height: 12),
                          _formCard(context, s, club),
                        ],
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

  // -------------------------------------------------------------- numbers

  int _shortfalls(AppState s) {
    final out = 11 - s.startingXI.length;
    final hurt = s.startingXI
        .where((p) => s.injured(p.id) || s.suspended(p.id))
        .length;
    final bench = s.benchPlayersFor(s.club!).length;
    return (out + hurt + (7 - bench)).clamp(0, 30);
  }

  String _clockText(Duration d) {
    if (d.isNegative) return S.t('بدأت', 'Kicked off');
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  int _squadStatus(AppState s, Club club) {
    final xi = s.startingXI;
    final fit = xi.isEmpty
        ? 0.0
        : xi.map((p) => s.fitnessPct(p.id)).reduce((a, b) => a + b) / xi.length;
    final complete = xi.length / 11.0;
    final hurt = xi.where((p) => s.injured(p.id) || s.suspended(p.id)).length;
    final score =
        (fit * 0.5) + (complete * 100 * 0.3) + ((1 - hurt / 11) * 100 * 0.2);
    return score.round().clamp(0, 100);
  }

  // ------------------------------------------------------------- top bar

  Widget _topBar(BuildContext context, AppState s) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF241338), Color(0xFF2A0F3E)],
        ),
      ),
      child: Row(
        children: [
          const MenuButton(current: 'home'),
          const SizedBox(width: 8),
          ClubBadge(club: s.club, size: 34),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.club?.name(s.arabic) ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 17, weight: FontWeight.w800),
                ),
                const SizedBox(height: 1),
                Text(
                  prepCountdown(s.prepDaysLeft, s.arabic) != null
                      ? S.t(
                          'الدوري المصري · ${prepCountdown(s.prepDaysLeft, true)}',
                          'Egyptian League · ${prepCountdown(s.prepDaysLeft, false)}')
                      : S.t('الدوري المصري · الجولة ${s.currentRound}',
                          'Egyptian League · Round ${s.currentRound}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w600, color: C.muted),
                ),
              ],
            ),
          ),
          MoneyPill(amount: s.budget),
          Icon3D(
            icon: Icons.notifications,
            color: C.tabActive,
            count: s.claimableRewards,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------- round buttons

  Widget _roundButtons(BuildContext context, AppState s) {
    final gaps = _shortfalls(s);
    return Row(
      children: [
        Expanded(
          child: _pill(
            context,
            icon: Icons.sports_soccer,
            label: S.t('تحضير الماتش', 'Match preparation'),
            count: gaps,
            danger: gaps > 0,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FormationScreen()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pill(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int count,
    required bool danger,
    required VoidCallback onTap,
  }) {
    return Material(
      borderRadius: BorderRadius.circular(10),
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF68299E), Color(0xFF4B1C74)],
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(color: Color(0x591FA34A), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            height: 44,
            constraints: const BoxConstraints(minWidth: 190),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(icon, size: 20, color: C.cream),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(size: 15, weight: FontWeight.w800, color: C.cream)),
                ),
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: count > 0
                        ? (danger ? const Color(0xFFF0A6A6) : C.accentSoft)
                        : const Color(0xFF757170),
                    shape: BoxShape.circle,
                  ),
                  child: Text('$count',
                      style: numStyle(
                          size: 15,
                          weight: FontWeight.w800,
                          color: count > 0 && danger ? C.cream : C.accentDeep)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------- match card

  Widget _matchCard(BuildContext context, AppState s, Club club, bool wide) {
    final f = s.myFixture;
    final home = f == null ? null : s.clubById(f.homeId);
    final away = f == null ? null : s.clubById(f.awayId);
    final status = _squadStatus(s, club);
    final (label, color) = status >= 85
        ? (S.t('ممتاز', 'Excellent'), C.green)
        : status >= 65
            ? (S.t('جيد', 'Good'), const Color(0xFF68299E))
            : status >= 45
                ? (S.t('متوسط', 'Average'), const Color(0xFFF2C230))
                : (S.t('ضعيف', 'Poor'), const Color(0xFFF0A6A6));

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: wide ? 720 : 520),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Color(0x8C000000), blurRadius: 30, offset: Offset(0, 14)),
            BoxShadow(color: Color(0x3368299E), blurRadius: 22, offset: Offset(0, 0)),
          ],
        ),
        child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: wide ? 360 : 250,
          decoration: BoxDecoration(
            color: C.surface,
            border: Border.all(color: const Color(0x40EFE7DA)),
          ),
          child: f == null
              ? Center(
                  child: Text(
                      S.t('مفيش ماتش مجدول ليك في الجولة دي',
                          'No fixture for you in this round'),
                      style: ts(size: 16, weight: FontWeight.w700)))
              : Stack(
                  children: [
                    const Positioned.fill(child: StadiumBackdrop()),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.transparent,
                              const Color(0xD912101A),
                              const Color(0xFF12101A),
                            ],
                            stops: const [0.0, 0.42, 0.72, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: Column(
                        children: [
                          Container(
                            height: 26,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: C.topBar,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.schedule, size: 14, color: C.cream),
                                const SizedBox(width: 5),
                                Text(
                                  '${S.t('الجولة ${f.round}', 'Round ${f.round}')} · ${S.t('متبقي', 'left')} ${_clockText(s.untilKickoff)}',
                                  style: numStyle(
                                      size: 15,
                                      weight: FontWeight.w700,
                                      color: C.cream),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: _team(s, home, compact: !wide)),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _ratingCircle(home, wideRatings: wide ? 50 : 42),
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(horizontal: 8),
                                    child: Container(
                                      width: wide ? 62 : 50,
                                      height: wide ? 62 : 50,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [Color(0xFF7A34B8), Color(0xFF3D1263)],
                                        ),
                                        border: Border.all(
                                            color: const Color(0x66F2C230), width: 1.5),
                                        boxShadow: const [
                                          BoxShadow(
                                              color: Color(0x99000000),
                                              blurRadius: 14,
                                              offset: Offset(0, 5)),
                                          BoxShadow(
                                              color: Color(0x3368299E),
                                              blurRadius: 18,
                                              offset: Offset(0, 0)),
                                        ],
                                      ),
                                      child: Text('VS',
                                          style: numStyle(
                                              size: wide ? 22 : 18,
                                              weight: FontWeight.w900,
                                              color: C.cream)),
                                    ),
                                  ),
                                  _ratingCircle(away, wideRatings: wide ? 50 : 42),
                                ],
                              ),
                              Expanded(child: _team(s, away, compact: !wide)),
                            ],
                          ),
                          SizedBox(height: wide ? 10 : 6),
                          Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xCC12101A),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0x33EFE7DA)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(11),
                                    child: Container(
                                      height: wide ? 22 : 18,
                                      color: const Color(0xFF281E37),
                                      child: FractionallySizedBox(
                                        alignment: AlignmentDirectional.centerStart,
                                        widthFactor: (status / 100).clamp(0.02, 1.0),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(colors: [
                                              color.withValues(alpha: 0.85),
                                              color,
                                            ]),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('$label · $status%',
                                    style: numStyle(
                                        size: wide ? 15 : 13,
                                        weight: FontWeight.w800,
                                        color: color)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
      ),
    );
  }

  Widget _team(AppState s, Club? c, {bool compact = false}) {
    final mine = c != null && c.id == s.club?.id;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClubBadge(club: c, size: compact ? 56 : 72),
        SizedBox(height: compact ? 3 : 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xB3100A1C),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
              '${c?.name(s.arabic) ?? ''} · ${mine ? S.t('أنت', 'You') : S.t('مدير آلي', 'CPU')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(
                  size: compact ? 12 : 15,
                  weight: FontWeight.w700,
                  color: C.cream)),
        ),
      ],
      ),
    );
  }

  Widget _ratingCircle(Club? c, {double wideRatings = 48}) {
    final v = c?.rating ?? 0;
    return Container(
      width: wideRatings,
      height: wideRatings,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: C.surface,
        border: Border.all(color: C.tabActive, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x26000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Text(v == 0 ? '—' : v.toStringAsFixed(0),
          style: numStyle(size: 16, weight: FontWeight.w800, color: C.tabActive)),
    );
  }

  // ------------------------------------------------------------ four cards

  Widget _fourCards(BuildContext context, AppState s, Club club) {
    final session = s.sessions.firstWhere((x) => x != null && !x.claimed,
        orElse: () => null);
    final gaps = _shortfalls(s);
    final hurt =
        club.players.where((p) => s.injured(p.id) || s.suspended(p.id)).length;
    final prepLine = gaps > 0
        ? S.t('التشكيلة ناقصة $gaps', 'Line-up $gaps short')
        : (hurt > 0
            ? S.t('$hurt مصابين', '$hurt injured')
            : S.t('جاهز للماتش', 'Ready to play'));

    final cards = <Widget>[
      _infoCard(
        context,
        icon: Icons.fitness_center,
        iconColor: const Color(0xFFB071E8),
        title: S.t('التدريب', 'Training'),
        line: session == null
            ? S.t('مفيش حصة شغالة', 'No session running')
            : (session.settled
                ? S.t('جاهز للاستلام', 'Ready to collect')
                : _clockText(session.endsAt.difference(appNow()))),
        lineColor: session != null && session.settled ? C.green : C.muted,
        action: session == null ? S.t('ابدأ', 'Start') : null,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TrainingScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.sports_soccer,
        iconColor: const Color(0xFF68299E),
        title: S.t('تحضير الماتش', 'Match preparation'),
        line: prepLine,
        lineColor: gaps > 0 ? const Color(0xFFF0A6A6) : C.green,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FormationScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.swap_horiz,
        iconColor: const Color(0xFF68299E),
        title: S.t('طلبات الانتقالات', 'Transfer requests'),
        line: S.t(
            '${s.myAsks.length} من ${AppState.maxAsks} طلبات',
            '${s.myAsks.length} of ${AppState.maxAsks} requests'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TransfersScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.emoji_events,
        iconColor: const Color(0xFFF2C230),
        title: S.t('الكأس', 'The cup'),
        line: s.cupChampionId != null
            ? S.t('خلصت — البطل اتحدد', 'Finished')
            : s.cupRound > 0
                ? S.t(s.currentCupRoundName, s.cupRoundNameEn)
                : S.t('لسه ما بدأش', 'Not started yet'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CupScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.rule,
        iconColor: const Color(0xFFB071E8),
        title: S.t('قواعد الانتقالات', 'Transfer rules'),
        line: S.t('${club.players.length}/${AppState.maxSquad} لاعب',
            '${club.players.length}/${AppState.maxSquad} players'),
      ),
      _scorersCard(context, s, club),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final c in cards) SizedBox(width: w, child: c)],
        );
      },
    );
  }

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String line,
    Color? lineColor,
    String? action,
    VoidCallback? onTap,
  }) {
    final compact = MediaQuery.sizeOf(context).width < 1000;
    final body = Container(
      height: compact ? 110 : 128,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1821), Color(0xFF281E37)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF433F44)),
        boxShadow: const [
          BoxShadow(color: Color(0x2E000000), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: compact
          ? Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  iconColor.withValues(alpha: 0.26),
                  iconColor.withValues(alpha: 0.12),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: iconColor.withValues(alpha: 0.22)),
            ),
            child: Icon(icon, size: compact ? 22 : 30, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: compact ? 15 : 18, weight: FontWeight.w800)
                        .copyWith(shadows: const [
                      Shadow(color: Color(0x26000000), blurRadius: 2),
                    ])),
                const SizedBox(height: 3),
                Text(line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                        size: compact ? 12 : 13,
                        weight: FontWeight.w600,
                        color: compact && action != null
                            ? C.green
                            : (lineColor ?? C.muted))),
              ],
            ),
          ),
        ],
      )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            iconColor.withValues(alpha: 0.26),
                            iconColor.withValues(alpha: 0.12),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: iconColor.withValues(alpha: 0.22)),
                      ),
                      child: Icon(icon, size: 30, color: iconColor),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(size: 18, weight: FontWeight.w800)
                                  .copyWith(shadows: const [
                                Shadow(color: Color(0x26000000), blurRadius: 2),
                              ])),
                          const SizedBox(height: 3),
                          Text(line,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(
                                  size: 15,
                                  weight: FontWeight.w600,
                                  color: lineColor ?? C.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (action != null)
                  Container(
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF68299E), Color(0xFF4B1C74)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x591FA34A),
                            blurRadius: 10,
                            offset: Offset(0, 3)),
                      ],
                    ),
                    child: Text(action,
                        style: ts(
                            size: 15, weight: FontWeight.w800, color: C.cream)),
                  ),
              ],
            ),
    );
    if (onTap == null) return body;
    return InkWell(borderRadius: BorderRadius.circular(12), onTap: onTap, child: body);
  }

  // ---------------------------------------------------------- missions

  Widget _missionsCard(BuildContext context, AppState s) {
    final open = s.missions.where((m) => !m.claimed).take(2).toList();
    return _Panel(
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
                  color: const Color(0xFFB071E8),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.flag, size: 18, color: C.cream),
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
                      style: numStyle(size: 15, weight: FontWeight.w800, color: C.cream)),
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
                    child: Text(s.arabic ? m.def.titleAr : m.def.titleEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15, weight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: C.accent.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(9),
                      border:
                          Border.all(color: C.accent.withValues(alpha: 0.55)),
                    ),
                    child: Text(egpShort(m.def.reward),
                        style: numStyle(
                            size: 15, weight: FontWeight.w800, color: C.cream)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: SizedBox(
              height: 30,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MissionsScreen()),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  side: const BorderSide(color: C.cardBorder),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9)),
                ),
                child: Text(S.t('المهام', 'Missions'),
                    style: ts(size: 15, weight: FontWeight.w700, color: C.cream)),
              ),
            ),
          ),
        ],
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
    return _Panel(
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
                    style: ts(size: 18, weight: FontWeight.w800)),
              ),
              Text(S.t('الجولة ${s.currentRound}', 'Matchday ${s.currentRound}'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < shown.length; i++)
            _tableRow(context, s,
                rank: from + i + 1, row: shown[i], mine: shown[i].clubId == club.id),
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

  Widget _lastResultCard(BuildContext context, AppState s, Club club) {
    MatchResult? last;
    var round = 0;
    for (final e in s.results.entries) {
      final r = e.value;
      if (r.homeId != club.id && r.awayId != club.id) continue;
      final n = int.tryParse(e.key.split('_').first) ?? 0;
      if (n > round) {
        round = n;
        last = r;
      }
    }
    return _Panel(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('آخر نتيجة', 'Last result'),
              style: ts(size: 18, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (last == null)
            Text(S.t('مفيش ماتش خلص', 'Nothing played yet'),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted))
          else
            Row(
              children: [
                ClubBadge(club: s.clubById(last.homeId), size: 24),
                const SizedBox(width: 6),
                Text('${last.homeGoals}', style: numStyle(size: 16, weight: FontWeight.w800)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('-', style: ts(size: 15, weight: FontWeight.w800, color: C.muted)),
                ),
                Text('${last.awayGoals}', style: numStyle(size: 16, weight: FontWeight.w800)),
                const SizedBox(width: 6),
                ClubBadge(club: s.clubById(last.awayId), size: 24),
                const Spacer(),
                Text(S.t('الجولة $round', 'Round $round'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _scorersCard(BuildContext context, AppState s, Club club) {
    final scored = club.players.where((p) => (p.goals ?? 0) > 0).toList()
      ..sort((a, b) => (b.goals ?? 0).compareTo(a.goals ?? 0));
    final byGoals = scored.isNotEmpty;
    final list = byGoals
        ? scored
        : (List<Player>.from(club.players)
          ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0)));
    final top = list.take(3).toList();
    Widget row(int i, Player p) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2A2036),
                  border: Border.all(color: C.warning.withValues(alpha: 0.6)),
                ),
                child: Text('${i + 1}',
                    style: numStyle(size: 15, weight: FontWeight.w900, color: C.warning)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(s.arabic ? p.ar : p.en,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 15, weight: FontWeight.w700, color: C.cream)),
              ),
              Flexible(
                child: Text(s.arabic ? posNameAr(p.posAr, p.pos) : p.pos,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        ts(size: 15, weight: FontWeight.w600, color: C.muted)),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: C.green.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: C.green.withValues(alpha: 0.5)),
                ),
                child: Text(
                    byGoals ? '${p.goals} ${S.t('هدف', 'G')}' : '${p.rating ?? 0}',
                    style: numStyle(size: 15, weight: FontWeight.w800, color: C.green)),
              ),
            ],
          ),
        );
    return _Panel(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                    byGoals
                        ? S.t('هدافين الفريق', 'Team scorers')
                        : S.t('أعلى تقييم', 'Top rated'),
                    style: ts(size: 18, weight: FontWeight.w800)),
              ),
              Text(
                  byGoals
                      ? S.t('${scored.length} لاعب سجّل', '${scored.length} scorers')
                      : S.t('تقييم', 'Rating'),
                  style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
            ],
          ),
          const SizedBox(height: 4),
          if (top.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(S.t('مفيش أهداف لسه الموسم ده', 'No goals yet this season'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            )
          else
            for (var i = 0; i < top.length; i++) row(i, top[i]),
        ],
      ),
    );
  }

  Widget _quickStatsCard(BuildContext context, AppState s, Club club) {
    final rank = s.rankOf(club.id);
    final row = s.table.where((r) => r.clubId == club.id).firstOrNull;
    final fit = s.squadFitness.round();
    Widget line(String k, String v, Color c) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(
                  child: Text(k,
                      style: ts(size: 15, weight: FontWeight.w600, color: C.muted))),
              Text(v, style: numStyle(size: 16, weight: FontWeight.w800, color: c)),
            ],
          ),
        );
    return _Panel(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('إحصائيات سريعة', 'Quick stats'),
              style: ts(size: 18, weight: FontWeight.w800).copyWith(
                  shadows: const [
                    Shadow(color: Color(0x26000000), blurRadius: 2),
                  ])),
          const SizedBox(height: 2),
          line(S.t('الترتيب', 'Rank'), '$rank', C.tabActive),
          line(S.t('النقاط', 'Points'), '${row?.points ?? 0}', C.cream),
          line(S.t('اللياقة', 'Fitness'), '$fit%',
              fit >= 80 ? C.green : (fit >= 55 ? C.warning : const Color(0xFFF0A6A6))),
        ],
      ),
    );
  }

  Widget _formCard(BuildContext context, AppState s, Club club) {
    final rows = <(int, String)>[];
    for (final e in s.results.entries) {
      final r = e.value;
      final home = r.homeId == club.id;
      if (!home && r.awayId != club.id) continue;
      final mineGoals = home ? r.homeGoals : r.awayGoals;
      final theirs = home ? r.awayGoals : r.homeGoals;
      final tag = mineGoals > theirs ? 'W' : (mineGoals == theirs ? 'D' : 'L');
      final round = int.tryParse(e.key.split('_').first) ?? 0;
      rows.add((round, tag));
    }
    rows.sort((a, b) => a.$1.compareTo(b.$1));
    final last = rows.length <= 5 ? rows : rows.sublist(rows.length - 5);
    Color tone(String t) => t == 'W' ? C.green : (t == 'D' ? C.warning : C.red);
    return _Panel(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('آخر 5 نتائج', 'Last five'),
              style: ts(size: 18, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (last.isEmpty)
            Text(S.t('مفيش نتائج', 'No results yet'),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted))
          else
            Row(
              children: [
                for (final r in last)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tone(r.$2).withValues(alpha: 0.22),
                        border: Border.all(color: tone(r.$2)),
                      ),
                      child: Text(r.$2,
                          style: numStyle(
                              size: 15,
                              weight: FontWeight.w900,
                              color: tone(r.$2))),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _nextRoundCard(BuildContext context, AppState s, Club club) {
    final round = s.currentRound + 1;
    final list =
        s.schedule.where((f) => f.round == round).take(3).toList();
    return _Panel(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(S.t('الجولة الجاية', 'Next round'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 18, weight: FontWeight.w800).copyWith(
                        shadows: const [
                          Shadow(color: Color(0x26000000), blurRadius: 2),
                        ])),
              ),
              Text(S.t('الجولة $round', 'Round $round'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ],
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Text(S.t('مفيش جولات باقية', 'No rounds left'),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted))
          else
            for (final f in list)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    ClubBadge(club: s.clubById(f.homeId), size: 22),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                          '${s.clubById(f.homeId)?.name(s.arabic) ?? ''} × ${s.clubById(f.awayId)?.name(s.arabic) ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(size: 15, weight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 6),
                    ClubBadge(club: s.clubById(f.awayId), size: 22),
                  ],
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
      1 => const Color(0xFFF2C230),
      2 => const Color(0xFFB1ABA4),
      3 => const Color(0xFFF2C230),
      _ => null,
    };
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: mine
            ? C.selected
            : (rank.isEven ? const Color(0xFF281E37) : C.surface),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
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
                    color: medal == null ? C.muted : C.cream)),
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
          Text('${row.points}',
              style: numStyle(size: 16, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// Home-screen card chrome: a lifted, edged panel so the dashboard reads as
/// stacked surfaces instead of flat rectangles.
class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _Panel({required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF241D33), Color(0xFF151220)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x2EEFE7DA)),
        boxShadow: const [
          BoxShadow(color: Color(0x73000000), blurRadius: 26, offset: Offset(0, 12)),
          BoxShadow(color: Color(0x1AEFE7DA), blurRadius: 1, offset: Offset(0, -1)),
        ],
      ),
      child: child,
    );
  }
}
