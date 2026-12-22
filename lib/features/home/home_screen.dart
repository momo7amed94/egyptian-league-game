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
import '../league/league_tabs.dart';

/// The manager's home, built the way the reference screens are: a navy bar,
/// the two round buttons, the match card with a live countdown and the squad
/// bar, then the four cards and the table.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _left = ScrollController();
  final _right = ScrollController();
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
    _left.dispose();
    _right.dispose();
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
                        padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
                        children: [
                          _roundButtons(context, s),
                          const SizedBox(height: 10),
                          Center(child: _matchCard(context, s, club, wide)),
                          const SizedBox(height: 12),
                          _fourCards(context, s, club),
                        ],
                      )),
                    ),
                    Expanded(
                      flex: 5,
                      child: _fade(ListView(
                        controller: _right,
                        padding: const EdgeInsets.fromLTRB(6, 10, 12, 8),
                        children: [
                          _missionsCard(context, s),
                          const SizedBox(height: 12),
                          _tableCard(context, s, club),
                          const SizedBox(height: 12),
                          _lastResultCard(context, s, club),
                          const SizedBox(height: 12),
                          _nextRoundCard(context, s, club),
                          const SizedBox(height: 12),
                          _quickStatsCard(context, s, club),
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
          stops: [0.0, 0.95, 1.0],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: child,
      );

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
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final sec = d.inSeconds % 60;
    return '$h${S.t('س', 'h')} $m${S.t('د', 'm')} $sec${S.t('ث', 's')}';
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
          colors: [Color(0xFF0B3355), Color(0xFF052239)],
        ),
      ),
      child: Row(
        children: [
          const MenuButton(current: 'home'),
          Expanded(child: Center(child: MoneyPill(amount: s.budget))),
          Icon3D(
            icon: Icons.videocam,
            color: const Color(0xFF1396E6),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LiveMatchScreen()),
            ),
          ),
          const SizedBox(width: 10),
          Icon3D(
            icon: Icons.work,
            color: const Color(0xFFE0A21B),
            count: _shortfalls(s) > 0 ? _shortfalls(s) : 0,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FormationScreen()),
            ),
          ),
          const SizedBox(width: 10),
          Icon3D(
            icon: Icons.notifications,
            color: const Color(0xFFE0A21B),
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
        const SizedBox(width: 10),
        Expanded(
          child: _pill(
            context,
            icon: Icons.notifications_active,
            label: S.t('الإشعارات', 'Notifications'),
            count: s.claimableRewards,
            danger: false,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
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
            colors: [Color(0xFF1FA34A), Color(0xFF178A3D)],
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
                Icon(icon, size: 20, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(size: 15, weight: FontWeight.w800, color: Colors.white)),
                ),
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: count > 0
                        ? (danger ? const Color(0xFFD93A3A) : Colors.white)
                        : const Color(0xFF9AA7B4),
                    shape: BoxShape.circle,
                  ),
                  child: Text('$count',
                      style: numStyle(
                          size: 15,
                          weight: FontWeight.w800,
                          color: count > 0 && danger ? Colors.white : const Color(0xFF043B6E))),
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
            ? (S.t('جيد', 'Good'), const Color(0xFF1FA34A))
            : status >= 45
                ? (S.t('متوسط', 'Average'), const Color(0xFFE0A21B))
                : (S.t('ضعيف', 'Poor'), const Color(0xFFD93A3A));

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: wide ? 720 : 520),
      child: Container(
        height: wide ? 250 : 176,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE1E8F0)),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: f == null
            ? Center(
                child: Text(S.t('مفيش ماتش مجدول ليك في الجولة دي',
                    'No fixture for you in this round'),
                    style: ts(size: 16, weight: FontWeight.w700)))
            : Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: (wide ? 250 : 176) * (wide ? 0.80 : 0.90),
                    child: ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(16)),
                      child: const StadiumBackdrop(),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: (wide ? 250 : 176) * (wide ? 0.80 : 0.90),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius:
                            const BorderRadius.vertical(top: Radius.circular(16)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.transparent,
                            Colors.white.withValues(alpha: 0.92),
                            Colors.white,
                          ],
                          stops: const [0.0, 0.88, 0.98, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Column(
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
                        const Icon(Icons.schedule, size: 14, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          '${S.t('الجولة ${f.round}', 'Round ${f.round}')} · ${_clockText(s.untilKickoff)}',
                          style: numStyle(
                              size: 15, weight: FontWeight.w700, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: wide ? 6 : 3),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: _team(s, home, compact: !wide)),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ratingCircle(home, wideRatings: wide ? 48 : 40),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  child: Text('VS',
                                      style: ts(
                                          size: wide ? 32 : 22,
                                          weight: FontWeight.w900,
                                          color: C.accent)),
                                ),
                                _ratingCircle(away, wideRatings: wide ? 48 : 40),
                              ],
                            ),
                          ],
                        ),
                        Expanded(child: _team(s, away, compact: !wide)),
                      ],
                    ),
                  ),
                  SizedBox(height: wide ? 4 : 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                    children: [
                      Container(
                        width: wide ? 24 : 20,
                        height: wide ? 24 : 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: C.topBar,
                          shape: BoxShape.circle,
                          border: Border.all(color: C.accent, width: 1.4),
                        ),
                        child: Text(
                          (s.club?.name(s.arabic) ?? '?').characters.first,
                          style: ts(size: 15, weight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Container(
                            height: wide ? 22 : 18,
                            color: const Color(0xFFE8EEF5),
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
                ],
              ),
      ),
    );
  }

  Widget _team(AppState s, Club? c, {bool compact = false}) {
    final mine = c != null && c.id == s.club?.id;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClubBadge(club: c, size: compact ? 44 : 64),
        SizedBox(height: compact ? 3 : 6),
        Text(c?.name(s.arabic) ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(
                size: compact ? 14 : 16,
                weight: FontWeight.w800,
                color: Colors.white).copyWith(shadows: const [
              Shadow(color: Color(0x99000000), blurRadius: 4, offset: Offset(0, 1)),
            ])),
        Text(mine ? S.t('أنت', 'You') : S.t('مدير آلي', 'CPU manager'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(
                size: compact ? 11 : 13,
                weight: FontWeight.w600,
                color: const Color(0xE6FFFFFF)).copyWith(shadows: const [
              Shadow(color: Color(0xB3000000), blurRadius: 3, offset: Offset(0, 1)),
            ])),
      ],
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
        color: Colors.white,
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
        iconColor: const Color(0xFF2E86DE),
        title: S.t('التدريب', 'Training'),
        line: session == null
            ? S.t('مفيش حصة شغالة', 'No session running')
            : (session.settled
                ? S.t('جاهز للاستلام', 'Ready to collect')
                : _clockText(session.endsAt.difference(DateTime.now()))),
        lineColor: session != null && session.settled ? C.green : C.muted,
        action: session == null ? S.t('ابدأ', 'Start') : null,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TrainingScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.sports_soccer,
        iconColor: const Color(0xFF1FA34A),
        title: S.t('تحضير الماتش', 'Match preparation'),
        line: prepLine,
        lineColor: gaps > 0 ? const Color(0xFFD93A3A) : C.green,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FormationScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.swap_horiz,
        iconColor: const Color(0xFFE0A21B),
        title: S.t('لستة الانتقالات', 'Transfer list'),
        line: S.t('${s.myAsks.length} من ٤', '${s.myAsks.length} of 4'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TransfersScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.emoji_events,
        iconColor: const Color(0xFFC9A227),
        title: S.t('الكأس', 'The cup'),
        line: s.cupChampionId != null
            ? S.t('خلصت — البطل اتحدد', 'Finished')
            : S.t('دور ${s.cupRound}', 'Round ${s.cupRound}'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CupScreen()),
        ),
      ),
      _infoCard(
        context,
        icon: Icons.rule,
        iconColor: const Color(0xFF7A5CF0),
        title: S.t('قواعد الانتقالات', 'Transfer rules'),
        line: S.t('${club.players.length}/${AppState.maxSquad} لاعب',
            '${club.players.length}/${AppState.maxSquad} players'),
      ),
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
          colors: [Color(0xFFFFFFFF), Color(0xFFF2F6FA)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE1E8F0)),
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
                                  size: 13,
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
                        colors: [Color(0xFF1FA34A), Color(0xFF178A3D)],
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
                            size: 14, weight: FontWeight.w800, color: Colors.white)),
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
                    child: Text(s.arabic ? m.def.titleAr : m.def.titleEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15, weight: FontWeight.w600)),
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
    return CardBox(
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
                      style: ts(size: 13, weight: FontWeight.w600, color: C.muted))),
              Text(v, style: numStyle(size: 16, weight: FontWeight.w800, color: c)),
            ],
          ),
        );
    return CardBox(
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
          line(S.t('النقاط', 'Points'), '${row?.points ?? 0}', C.topBar),
          line(S.t('اللياقة', 'Fitness'), '$fit%',
              fit >= 80 ? C.green : (fit >= 55 ? C.warning : const Color(0xFFD93A3A))),
        ],
      ),
    );
  }

  Widget _nextRoundCard(BuildContext context, AppState s, Club club) {
    final round = s.currentRound + 1;
    final list =
        s.schedule.where((f) => f.round == round).take(3).toList();
    return CardBox(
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
                  style: ts(size: 13, weight: FontWeight.w400, color: C.muted)),
            ],
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Text(S.t('مفيش جولات باقية', 'No rounds left'),
                style: ts(size: 13, weight: FontWeight.w400, color: C.muted))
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
                          style: ts(size: 13, weight: FontWeight.w600)),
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
      1 => const Color(0xFFE3B341),
      2 => const Color(0xFFBFC5CC),
      3 => const Color(0xFFC58A5A),
      _ => null,
    };
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: mine
            ? C.selected
            : (rank.isEven ? const Color(0xFFF4F8FC) : Colors.white),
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
          Text('${row.points}',
              style: numStyle(size: 16, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}
