import 'package:egyptleague/data/positions.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../extra/extra_screens.dart';
import 'training_screen.dart';
import '../extra/more_screens.dart';
import 'player_sheet.dart';
import 'player_screen.dart';
import 'formation_screen.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});
  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  String _g = 'ALL';

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const _NoClub();
    final ar = s.arabic;
    final list = _g == 'ALL' ? club.byRating : club.ofGroup(_g);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  children: [
                    GoldChip(label: S.t('\u2066${arPlayer(club.players.length)}\u2069',
                        '${club.players.length} players')),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _navChip(S.t('تدريب', 'Training'),
                                () => const TrainingScreen(),
                                badge: AppState.I.readyTrainingCount),
                            const SizedBox(width: 6),
                            _navChip(S.t('مالية', 'Finance'), () => const FinanceScreen()),
                            const SizedBox(width: 6),
                            _navChip(S.t('تطوير', 'Develop'), () => const DevelopmentScreen()),
                            const SizedBox(width: 6),
                            _navChip(S.t('الاستاد', 'Stadium'), () => const StadiumScreen()),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    ClubBadge(club: club, size: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(club.name(ar),
                              style: ts(size: 26, weight: FontWeight.w700)),
                          Text(
                            S.t('متوسط التقييم ${rating1(club.rating)}',
                                'Squad average ${rating1(club.rating)}'),
                            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                          ),
                        ],
                      ),
                    ),
                    _formationButton(context),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: CardBox(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      _stat(S.t('لياقة', 'Fitness'),
                          '\u2066${AppState.I.squadFitness}%\u2069'),
                      _stat(S.t('مزاج', 'Morale'),
                          '\u2066${AppState.I.squadMorale}%\u2069'),
                      _stat(S.t('فوز', 'Wins'), '${AppState.I.myWins}'),
                      _stat(S.t('خسارة', 'Losses'), '${AppState.I.myLosses}'),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _chip('ALL', S.t('الكل', 'All')),
                    _chip('GK', S.t('حراس', 'GK')),
                    _chip('DEF', S.t('دفاع', 'DEF')),
                    _chip('MID', S.t('وسط', 'MID')),
                    _chip('FWD', S.t('هجوم', 'FWD')),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ...list.map((p) => _row(context, p, club)),
              const SizedBox(height: 96),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navChip(String t, Widget Function() builder, {int badge = 0}) {
    return GestureDetector(behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => builder())),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: C.surface2,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: badge > 0 ? C.accent : C.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t, style: ts(size: 15, weight: FontWeight.w600, color: C.cream)),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 0),
                decoration: BoxDecoration(
                  color: C.accent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text('$badge',
                    style: numStyle(
                        size: 15, weight: FontWeight.w700, color: C.cream)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: numStyle(size: 17, weight: FontWeight.w700, color: C.accentSoft)),
            const SizedBox(height: 2),
            Text(label,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          ],
        ),
      );

  Widget _formationButton(BuildContext context) {
    return Material(
      color: C.surface2.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FormationScreen()),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.accent.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              const Icon(Icons.grid_view_rounded, size: 18, color: C.accent),
              const SizedBox(width: 6),
              Text(S.t('التشكيل', 'XI'),
                  style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String key, String label) {
    final active = _g == key;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Material(
        color: active ? C.accent.withValues(alpha: 0.16) : C.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _g = key),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: active ? C.accent : C.line),
            ),
            child: Text(label,
                style: ts(
                    size: 15,
                    weight: active ? FontWeight.w700 : FontWeight.w400,
                    color: active ? C.accentSoft : C.muted)),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Player p, Club club) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PlayerScreen(player: p)),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: C.surface2,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: C.line),
                  ),
                  child: Text(p.shirt?.toString() ?? '—',
                      style: ts(size: 15, weight: FontWeight.w700)),
                ),
                const SizedBox(width: 10),
                PlayerAvatar(player: p, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.ar,
                          maxLines: 2,
                          style: ts(size: 17, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        S.t(posNameAr(p.posAr, p.pos), '${p.pos} · ${ageOf(p.age)}y'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(egpShort(AppState.I.marketValue(p)),
                    style: ts(size: 15, weight: FontWeight.w600, color: C.accentSoft)),
                const SizedBox(width: 10),
                RatingPill(rating: p.rating, size: 44),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The team page with no club loaded: it says so instead of drawing nothing.
class _NoClub extends StatelessWidget {
  const _NoClub();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              S.t('مفيش نادي محمّل دلوقتي — اقفل اللعبة وافتحها تاني.',
                  'No club is loaded — close the game and open it again.'),
              textAlign: TextAlign.center,
              style: ts(size: 16, weight: FontWeight.w600, color: C.muted),
            ),
          ),
        ),
      ),
    );
  }
}
