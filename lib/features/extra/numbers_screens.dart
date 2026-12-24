import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// 27 — the two groups after the split
class SplitStandingsScreen extends StatelessWidget {
  const SplitStandingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = s.table;
    final top = rows.take(AppState.championshipSize).toList();
    final rest = rows.skip(AppState.championshipSize).toList();
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('ترتيب المجموعتين', 'Split standings'),
                subtitle: S.t('بيتحدد بعد الجولة 21', 'Set after round 21'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    _groupTitle(S.t('مجموعة البطولة', 'Championship group'),
                        S.t('${AppState.championshipSize} أندية', '${AppState.championshipSize} clubs')),
                    const SizedBox(height: 8),
                    for (var i = 0; i < top.length; i++) _row(top[i], i + 1, ar),
                    const SizedBox(height: 16),
                    _groupTitle(S.t('مجموعة الهبوط', 'Relegation group'),
                        S.t('${rest.length} نادي', '${rest.length} clubs')),
                    const SizedBox(height: 8),
                    for (var i = 0; i < rest.length; i++) _row(rest[i], i + 7, ar),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _groupTitle(String t, String sub) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(t, style: ts(size: 17, weight: FontWeight.w700)),
          Text(sub, style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
        ],
      );

  Widget _row(dynamic r, int rank, bool ar) {
    final c = AppState.I.clubById(r.clubId as int);
    final mine = c?.id == AppState.I.club?.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        color: mine ? C.selected : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            SizedBox(
                width: 24,
                child: Text('$rank', style: numStyle(size: 15, color: C.muted))),
            const SizedBox(width: 6),
            ClubBadge(club: c, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(c?.name(ar) ?? '',
                  maxLines: 2, style: ts(size: 15, weight: FontWeight.w600)),
            ),
            Text('${r.points}',
                style: numStyle(size: 16, weight: FontWeight.w700, color: C.accentSoft)),
          ],
        ),
      ),
    );
  }
}

/// 17 — season numbers
class SeasonNumbersScreen extends StatelessWidget {
  const SeasonNumbersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final clubs = s.clubs.length;
    final players = s.clubs.fold<int>(0, (a, c) => a + c.players.length);
    final rounds = s.schedule.map((f) => f.round).toSet().length;
    final matches = s.schedule.length;
    final avg = s.clubs.isEmpty
        ? 0.0
        : s.clubs.fold<double>(0, (a, c) => a + (c.rating ?? 0)) / s.clubs.length;
    final strongest = [...s.clubs]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final biggest = [...s.clubs]
      ..sort((a, b) => b.players.length.compareTo(a.players.length));
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('أرقام الموسم', 'Season numbers'),
                subtitle: S.t('قبل أول صافرة', 'Before the first whistle'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Column(
                        children: [
                          _kv(S.t('أندية', 'Clubs'), '$clubs'),
                          const Divider(height: 20, color: C.line),
                          _kv(S.t('لاعبين', 'Players'), '$players'),
                          const Divider(height: 20, color: C.line),
                          _kv(S.t('جولات المرحلة الأولى', 'First-phase rounds'), '$rounds'),
                          const Divider(height: 20, color: C.line),
                          _kv(S.t('ماتشات المرحلة الأولى', 'First-phase matches'), '$matches'),
                          const Divider(height: 20, color: C.line),
                          _kv(S.t('متوسط تقييم الدوري', 'League average rating'),
                              avg.toStringAsFixed(1)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('أرقام الأندية', 'Club numbers'),
                              style: ts(size: 17, weight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          _line(S.t('أقوى قايمة', 'Strongest squad'),
                              strongest.first.name(s.arabic),
                              club: strongest.first),
                          _line(S.t('أكبر قايمة', 'Largest squad'),
                              '${biggest.first.name(s.arabic)} · ${biggest.first.players.length}',
                              club: biggest.first),
                          _line(S.t('أصغر قايمة', 'Smallest squad'),
                              '${biggest.last.name(s.arabic)} · ${biggest.last.players.length}',
                              club: biggest.last),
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

  Widget _kv(String k, String v) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: ts(size: 16, weight: FontWeight.w600)),
          Text(v, style: numStyle(size: 17, weight: FontWeight.w700, color: C.accentSoft)),
        ],
      );

  Widget _line(String k, String v, {Club? club}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (club != null) ...[
                    ClubBadge(club: club, size: 16),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(v,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: ts(size: 15, weight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
