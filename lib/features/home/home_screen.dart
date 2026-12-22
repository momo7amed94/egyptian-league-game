import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../extra/missions_screen.dart';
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

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _topBar(context, club),
              if (s.roundAwaitingFirstOpen)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _hero(context, club),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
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
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: Row(
                  children: [
                    Text(
                      S.t('الدوري المصري', 'Egyptian Premier League'),
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                    ),
                    const Spacer(),
                    Text(
                      s.playedRounds == 0
                          ? S.t('لسه ما بدأش', 'Not started')
                          : S.t(
                              'المركز ${s.rankOf(club.id)} من ${s.clubs.length} · ${_points(s)} نقطة',
                              '${s.rankOf(club.id)} of ${s.clubs.length} · ${_points(s)} pts',
                            ),
                      style: numStyle(size: 15, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              if (s.seasonOver)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: CardBox(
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
                ),
            ],
          ),
        ),
      ),
    );
  }

  int _points(AppState s) {
    final id = s.club?.id;
    if (id == null) return 0;
    for (final row in s.table) {
      if (row.clubId == id) return row.points;
    }
    return 0;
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
          ClubBadge(club: club, size: 38),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
          _iconButton(Icons.storefront_outlined, () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MarketScreen()),
            );
          }),
          _iconButton(Icons.emoji_events_outlined, () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MissionsScreen()),
            );
          }, badge: s.claimableRewards > 0),
          _iconButton(Icons.search, () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ScoutScreen()),
            );
          }),
          _iconButton(Icons.menu, () => _menu(context)),
        ],
      ),
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onTap, {bool badge = false}) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Stack(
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
      ),
    );
  }

  String _money(int v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)} مليون';
    if (v >= 1000) return '${(v / 1000).round()} ألف';
    return '$v';
  }

  void _menu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            for (final item in const [
              ('الفريق', 'Team'),
              ('التشكيل', 'Line-up'),
              ('التدريب', 'Training'),
              ('السوق', 'Market'),
              ('السكاوت', 'Scout'),
              ('المهام', 'Missions'),
            ])
              ListTile(
                title: Text(
                  S.t(item.$1, item.$2),
                  style: ts(size: 16, weight: FontWeight.w600),
                ),
                trailing: const Icon(Icons.chevron_left, size: 20, color: C.faint),
                onTap: () => Navigator.of(ctx).pop(),
              ),
          ],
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
                    : S.t('فاضل ${_clock(left)}', '${_clock(left)} to go'),
                style: numStyle(size: 15, weight: FontWeight.w700, color: C.accentSoft),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _side(home, ar, s)),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Text('VS',
                    style: ts(size: 22, weight: FontWeight.w900, color: C.muted)),
              ),
              Expanded(child: _side(away, ar, s)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _side(Club? c, bool ar, AppState s) {
    final mine = c != null && c.id == s.club?.id;
    final form = _form(s, c?.id);
    return Column(
      children: [
        ClubBadge(club: c, size: 64),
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
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '$h س $m د';
    return '$m د';
  }

  // --------------------------------------------------------- action cards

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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
