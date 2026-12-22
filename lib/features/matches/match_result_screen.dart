import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import 'live_match_screen.dart';

/// The scoreboard: what the round's match finished, who scored, how the play
/// went and who played well.
class MatchResultScreen extends StatelessWidget {
  final Fixture? fixture;
  const MatchResultScreen({super.key, this.fixture});

  Fixture? _pick(AppState s) {
    if (fixture != null) return fixture;
    final played = s.schedule.where((f) => s.results.containsKey(f.id)).toList();
    if (played.isEmpty) return null;
    final mine = played.where(
        (f) => s.club != null && (f.homeId == s.club!.id || f.awayId == s.club!.id));
    final pool = mine.isNotEmpty ? mine.toList() : played;
    return pool.last;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final f = _pick(s);
    final r = f == null ? null : s.resultFor(f);
    if (f == null || r == null) {
      return PageShell(
        current: 'result',
        title: S.t('لوحة النتيجة', 'Scoreboard'),
        cards: [
          UiCard(
            CardBox(
              child: EmptyNote(
                text: S.t('مفيش ماتش خلص لسه', 'No match has finished yet'),
                icon: Icons.scoreboard_outlined,
              ),
            ),
          ),
        ],
      );
    }
    return PageShell(
      current: 'result',
      title: S.t('لوحة النتيجة', 'Scoreboard'),
      subtitle: S.t('الجولة ${f.round} · 2026/2027', 'Round ${f.round} · 2026/2027'),
      cards: [
        UiCard(_score(context, s, f, r), weight: 1.6),
        UiCard(_goals(s, f, r), weight: 1.4),
        UiCard(_stats(s, f, r), weight: 1.6),
        UiCard(_zones(r), weight: 1.2),
        UiCard(_ratings(s, f, r), weight: 1.8),
      ],
    );
  }

  Widget _score(BuildContext context, AppState s, Fixture f, MatchResult r) {
    final home = s.clubById(f.homeId);
    final away = s.clubById(f.awayId);
    return CardBox(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _side(home, s.arabic)),
              Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${r.homeGoals}',
                          style: ts(size: 40, weight: FontWeight.w900)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text('-',
                            style: ts(size: 30, weight: FontWeight.w700, color: C.muted)),
                      ),
                      Text('${r.awayGoals}',
                          style: ts(size: 40, weight: FontWeight.w900)),
                    ],
                  ),
                  Text(S.t('انتهت', 'Full time'),
                      style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
                ],
              ),
              Expanded(child: _side(away, s.arabic)),
            ],
          ),
          if (r.motmAr.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: C.badgeBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: C.badgeBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded, size: 16, color: C.warning),
                  const SizedBox(width: 6),
                  Text(
                      S.t('رجل الماتش: ${r.motmAr}', 'Man of the match: ${r.motmEn}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(size: 15, weight: FontWeight.w700, color: C.badgeText)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          GoldButton(
            label: S.t('شوف الأحداث', 'See the events'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => LiveMatchScreen(fixture: f)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _side(Club? c, bool ar) {
    return Column(
      children: [
        ClubBadge(club: c, size: 58),
        const SizedBox(height: 8),
        Text(c?.name(ar) ?? '',
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: ts(size: 16, weight: FontWeight.w700, height: 1.2)),
      ],
    );
  }

  Widget _goals(AppState s, Fixture f, MatchResult r) {
    final goals = r.events.where((e) => e.type == 'goal').toList();
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('الأهداف', 'Goals'), note: '${goals.length}'),
          const SizedBox(height: 6),
          if (goals.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(S.t('مفيش أهداف', 'No goals'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ),
          for (final e in goals)
            TapRow(
              leading: ClubBadge(club: s.clubById(e.clubId ?? -1), size: 24),
              title: S.t(e.textAr, e.textEn),
              trailing: Text('${e.minute}\u2032',
                  style: numStyle(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
            ),
        ],
      ),
    );
  }

  Widget _stats(AppState s, Fixture f, MatchResult r) {
    Widget line(String label, int home, int away) {
      final total = home + away;
      final share = total == 0 ? 0.5 : home / total;
      return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Column(
          children: [
            Row(
              children: [
                Text('$home', style: numStyle(size: 16, weight: FontWeight.w700)),
                Expanded(
                  child: Text(label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ),
                Text('$away', style: numStyle(size: 16, weight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Row(
                children: [
                  Expanded(
                    flex: (share * 100).round().clamp(1, 99),
                    child: Container(height: 5, color: C.accent),
                  ),
                  Expanded(
                    flex: ((1 - share) * 100).round().clamp(1, 99),
                    child: Container(height: 5, color: C.surface2),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('أرقام الماتش', 'Match numbers')),
          const SizedBox(height: 10),
          line(S.t('الاستحواذ', 'Possession'), r.homePossession, 100 - r.homePossession),
          line(S.t('التسديد', 'Shots'), r.homeShots, r.awayShots),
          line(S.t('على المرمى', 'On target'), r.homeOnTarget, r.awayOnTarget),
          line(S.t('الركنيات', 'Corners'), r.homeCorners, r.awayCorners),
        ],
      ),
    );
  }

  Widget _zones(MatchResult r) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('اللعب في الملعب', 'Where the play was')),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: C.accent.withValues(alpha: 0.10 + r.homeZones[i] / 260),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: C.line),
                        ),
                        child: Text('${r.homeZones[i]}',
                            style: numStyle(size: 16, weight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                          i == 0
                              ? S.t('دفاع', 'Def')
                              : (i == 1 ? S.t('وسط', 'Mid') : S.t('هجوم', 'Att')),
                          style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _ratings(AppState s, Fixture f, MatchResult r) {
    final rows = r.ratings.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final mine = <MapEntry<String, double>>[];
    final clubId = s.club?.id;
    for (final e in rows) {
      final p = s.playerById(e.key);
      if (p == null) continue;
      if (clubId != null && f.homeId != clubId && f.awayId != clubId) {
        mine.add(e);
        continue;
      }
      final inMine = s.club?.players.any((x) => x.id == e.key) ?? false;
      if (inMine) mine.add(e);
    }
    final shown = (mine.isEmpty ? rows : mine).take(9).toList();
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('تقييم اللاعبين', 'Player ratings'),
              note: '${shown.length}'),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            Text(notYet(),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          for (final e in shown)
            TapRow(
              leading: PlayerAvatar(player: s.playerById(e.key), size: 28),
              title: s.playerById(e.key)?.ar ?? e.key,
              trailing: Text(e.value.toStringAsFixed(1),
                  style: numStyle(
                      size: 16,
                      weight: FontWeight.w700,
                      color: e.value >= 7.5
                          ? C.green
                          : (e.value >= 6 ? C.cream : C.red))),
            ),
        ],
      ),
    );
  }
}
