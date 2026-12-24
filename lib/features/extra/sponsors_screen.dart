import 'package:flutter/material.dart';
import 'package:egypt_engine/economy.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// Who pays the club, how much each round, and what the league place is worth.
class SponsorsScreen extends StatelessWidget {
  const SponsorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) {
      return PageShell(
        current: 'sponsors',
        title: S.t('الرعاة', 'Sponsors'),
        cards: [UiCard(CardBox(child: Text(notYet(), style: ts(size: 15))))],
      );
    }
    final place = s.rankOf(club.id);
    final factor = _factor(place);
    final perRound = s.sponsorIncome;
    final roundsLeft =
        (AppState.leagueRounds - s.currentRound + 1).clamp(0, AppState.leagueRounds);
    return PageShell(
      current: 'sponsors',
      title: S.t('الرعاة', 'Sponsors'),
      subtitle: S.t('المركز $place من ${s.clubs.length}',
          'Place $place of ${s.clubs.length}'),
      cards: [
        UiCard(_thisRound(s, place, factor, perRound), weight: 1.4),
        UiCard(_season(s, perRound, roundsLeft), weight: 1.2),
        UiCard(_byPlace(s, place), weight: 2.2),
      ],
    );
  }

  double _factor(int place) => (Economy.sponsorFactorMax -
          (place - 1) * Economy.sponsorPositionStep)
      .clamp(Economy.sponsorFactorMin, Economy.sponsorFactorMax);

  Widget _thisRound(AppState s, int place, double factor, int perRound) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('الدخل لكل جولة', 'Income each round')),
          const SizedBox(height: 10),
          Text(egp(perRound),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: numStyle(size: 30, weight: FontWeight.w800, color: C.accentSoft)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(S.t('المركز', 'Place'), '$place'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(S.t('معامل الرعاية', 'Sponsor factor'),
                    '\u2066${(factor * 100).round()}%\u2069'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: StatTile(S.t('الأساس', 'Base'),
                    egpShort(Economy.sponsorBasePerRound)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(
                    S.t('الجولة', 'Round'),
                    '\u2066${s.currentRound}/${AppState.leagueRounds}\u2069'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _season(AppState s, int perRound, int roundsLeft) {
    final expected = perRound * roundsLeft;
    final total = s.seasonSponsor + expected;
    final pct = total <= 0 ? 0.0 : (s.seasonSponsor / total).clamp(0.0, 1.0);
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('الموسم', 'The season')),
          const SizedBox(height: 10),
          StatTile(S.t('مستلم من الرعاة', 'Collected'), egp(s.seasonSponsor)),
          const SizedBox(height: 8),
          StatTile(S.t('متوقع لباقي $roundsLeft جولة', 'Expected for $roundsLeft rounds'),
              egp(expected),
              color: C.accentSoft),
          const SizedBox(height: 8),
          StatTile(S.t('إجمالي الموسم', 'Season total'), egp(total)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: 10, color: C.surface2),
                FractionallySizedBox(
                  widthFactor: pct,
                  child: Container(height: 10, color: C.accentSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('\u2066${(pct * 100).round()}%\u2069',
                  style: numStyle(
                      size: 13, weight: FontWeight.w700, color: C.accentSoft)),
              const Spacer(),
              Text(S.t('اتقبض من إجمالي الموسم', 'Collected of the season'),
                  style: ts(size: 13, weight: FontWeight.w400, color: C.muted)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatTile(
                    S.t('باقي جولات', 'Rounds left'), '\u2066$roundsLeft\u2069'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatTile(S.t('لكل جولة', 'Each round'), egpShort(perRound)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _byPlace(AppState s, int place) {
    final n = s.clubs.length;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('الرعاية حسب المركز', 'Sponsor money by place'),
              note: '$n مركز'),
          const SizedBox(height: 6),
          for (var p = 1; p <= n; p++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: p == place ? C.accentDeep.withValues(alpha: 0.55) : null,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 26,
                    child: Text('$p',
                        style: numStyle(
                            size: 15,
                            weight: FontWeight.w700,
                            color: p == place ? C.accentSoft : C.muted)),
                  ),
                  ClubBadge(
                      club: s.clubById(
                          s.table.length >= p ? s.table[p - 1].clubId : -1),
                      size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.clubById(s.table.length >= p ? s.table[p - 1].clubId : -1)
                              ?.name(s.arabic) ??
                          '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                          size: 15,
                          weight: p == place ? FontWeight.w700 : FontWeight.w400),
                    ),
                  ),
                  Text(egpShort((Economy.sponsorBasePerRound * _factor(p)).round()),
                      style: numStyle(
                          size: 15,
                          weight: FontWeight.w700,
                          color: p == place ? C.accentSoft : C.cream)),
                ],
              ),
            ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
