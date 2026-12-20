import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../team/player_screen.dart';

/// صفحة أي نادي في الدوري: المدرب، القايمة، وملخص الفريق.
class ClubPageScreen extends StatelessWidget {
  final int clubId;
  const ClubPageScreen({super.key, required this.clubId});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final club = s.clubById(clubId);
    if (club == null) return const SizedBox.shrink();
    final squad = club.byRating;
    final strongest = squad.isEmpty ? null : squad.first;
    final scorer = _topScorer(s, club);
    final rank = s.rankOf(club.id);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              ScreenHeader(
                title: club.name(ar),
                subtitle: S.t('متوسط التقييم ${rating1(club.rating)}',
                    'Squad average ${rating1(club.rating)}'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  children: [
                    CardBox(
                      child: Row(
                        children: [
                          ClubBadge(club: club, size: 56),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(club.name(ar),
                                    style: ts(size: 22, weight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Text(
                                  S.t('${squad.length} لاعب · المركز ${rank == 0 ? '—' : '$rank'}',
                                      '${squad.length} players · rank ${rank == 0 ? '—' : '$rank'}'),
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _goalCard(s, club, rank),
                    const SizedBox(height: 12),
                    _facilitiesCard(s, club),
                    const SizedBox(height: 12),
                    _CoachCard(clubId: club.id),
                    const SizedBox(height: 12),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('ملخص الفريق', 'Team summary'),
                              style: ts(size: 17, weight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          _line(
                            S.t('الهداف', 'Top scorer'),
                            scorer == null
                                ? S.t('لسه مفيش أهداف', 'No goals yet')
                                : '${scorer.ar} · ${_goalsForClub(s, club, scorer)}',
                          ),
                          _line(
                            S.t('أقوى لاعب', 'Best player'),
                            strongest == null
                                ? '—'
                                : '${strongest.ar} · ${rating1(strongest.rating?.toDouble())}',
                          ),
                          _line(
                            S.t('قيمة القايمة', 'Squad value'),
                            _value(squad),
                          ),
                          _line(
                            S.t('أكبر لاعب', 'Oldest'),
                            _oldest(squad, ar),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(S.t('قايمة اللاعبين', 'Squad'),
                          style: ts(size: 17, weight: FontWeight.w700)),
                    ),
                    for (final p in squad)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => PlayerScreen(player: p))),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: C.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: C.cardBorder),
                          ),
                          child: Row(
                            children: [
                              PlayerAvatar(player: p, size: 38),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.ar,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ts(
                                            size: 16,
                                            weight: FontWeight.w600)),
                                    Text(p.posAr,
                                        style: ts(
                                            size: 15,
                                            weight: FontWeight.w400,
                                            color: C.muted)),
                                  ],
                                ),
                              ),
                              Text(rating1(p.rating?.toDouble()),
                                  style: numStyle(
                                      size: 17,
                                      weight: FontWeight.w700,
                                      color: C.accentSoft)),
                            ],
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

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
                child: Text(label,
                    style: ts(
                        size: 15, weight: FontWeight.w400, color: C.muted))),
            Text(value, style: ts(size: 16, weight: FontWeight.w600)),
          ],
        ),
      );

  static String _value(List<Player> squad) {
    var total = 0;
    for (final p in squad) {
      total += p.value ?? 0;
    }
    if (total == 0) return '—';
    return '${(total / 1000000).toStringAsFixed(1)} مليون جنيه';
  }

  static String _oldest(List<Player> squad, bool ar) {
    Player? best;
    for (final p in squad) {
      if (p.age == null) continue;
      if (best == null || (p.age ?? 0) > (best.age ?? 0)) best = p;
    }
    return best == null ? '—' : '${best.ar} · ${best.age}';
  }

  static Player? _topScorer(AppState s, Club club) {
    Player? best;
    var bestGoals = 0;
    for (final p in club.players) {
      final g = _goalsForClub(s, club, p);
      if (g > bestGoals) {
        bestGoals = g;
        best = p;
      }
    }
    return best;
  }

  static int _goalsForClub(AppState s, Club club, Player p) {
    var n = 0;
    for (final f in s.schedule) {
      if (f.homeId != club.id && f.awayId != club.id) continue;
      final r = s.results[f.id];
      if (r == null) continue;
      for (final e in r.events) {
        if (e.type != 'goal') continue;
        if (e.textAr.contains(p.ar)) n++;
      }
    }
    return n;
  }

  /// The club's ground and its money — the same numbers whether the club is
  /// mine or one the game runs.
  Widget _facilitiesCard(AppState s, Club club) {
    final mine = s.club?.id == club.id;
    final a = s.aiClubOf(club.id);
    final capacityLevel = mine ? s.capacityLevel : (a?.capacityLevel ?? 0);
    final pitchLevel = mine ? s.pitchLevel : (a?.pitchLevel ?? 0);
    final trainingLevel = mine ? s.trainingLevel : (a?.trainingLevel ?? 0);
    final budget = mine ? s.budget : (a?.budget ?? 0);
    final capacity = 18000 +
        ((club.rating ?? 50) * 600).round() +
        capacityLevel * AppState.seatsPerLevel;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.stadium_outlined, size: 20, color: C.accentSoft),
              const SizedBox(width: 10),
              Text(S.t('الاستاد والنادي', 'Ground and money'),
                  style: ts(size: 17, weight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          _line(S.t('سعة الاستاد', 'Capacity'),
              S.t('\u2066${_thousands(capacity)}\u2069 متفرج',
                  '\u2066${_thousands(capacity)}\u2069 seats')),
          _line(S.t('المدرجات', 'Stands'),
              S.t('مستوى $capacityLevel من 3', 'level $capacityLevel of 3')),
          _line(S.t('أرضية الملعب', 'Pitch'),
              S.t('مستوى $pitchLevel من 3', 'level $pitchLevel of 3')),
          _line(S.t('ملاعب التدريب', 'Training ground'),
              S.t('مستوى $trainingLevel من 3', 'level $trainingLevel of 3')),
          _line(S.t('رصيد النادي', 'Club balance'), egp(budget)),
        ],
      ),
    );
  }

  String _thousands(int n) {
    final s = '$n';
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  /// هدف الموسم — the board's target for this club, and where the club is
  /// against it today.
  Widget _goalCard(AppState s, Club club, int rank) {
    final g = s.seasonGoalFor(club.id);
    final done = rank > 0 && rank <= g.target;
    final col = done ? C.green : C.accentSoft;
    return CardBox(
      child: Row(
        children: [
          const Icon(Icons.flag_outlined, size: 20, color: C.accentSoft),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.t('هدف الموسم', 'Season goal'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                const SizedBox(height: 3),
                Text(S.t(g.ar, g.en),
                    style: ts(size: 17, weight: FontWeight.w700)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: col.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: col.withValues(alpha: 0.6)),
            ),
            child: Text(
                rank == 0
                    ? S.t('لسه', 'Not yet')
                    : (done
                        ? S.t('ماشي صح', 'On track')
                        : S.t('متأخر', 'Behind')),
                style: ts(size: 15, weight: FontWeight.w700, color: col)),
          ),
        ],
      ),
    );
  }
}

/// مدرب النادي: بيتقرأ من بروفايلات اللاعبين اللي اختاروا النادي.
class _NoCoach implements Exception {}

class _CoachCard extends StatelessWidget {
  final int clubId;
  const _CoachCard({required this.clubId});

  @override
  Widget build(BuildContext context) {
    final ready = AppState.I.uidOrEmpty.isNotEmpty;
    if (!ready) return _row('');
    return CardBox(
      child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('users')
            .where('club_id', isEqualTo: clubId)
            .limit(1)
            .get()
            .catchError((_) => throw _NoCoach()),
        builder: (context, snap) {
          String name = '';
          if (snap.hasData && snap.data!.docs.isNotEmpty) {
            name = (snap.data!.docs.first.data()['display_name'] as String? ?? '')
                .trim();
          }
          return _row(name);
        },
      ),
    );
  }

  Widget _row(String name) => Row(
        children: [
          Icon(Icons.person_outline, size: 20, color: C.accentSoft),
          const SizedBox(width: 10),
          Expanded(
            child: Text(S.t('المدرب', 'Manager'),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          ),
          Text(
            name.isEmpty ? S.t('لسه مفيش مدرب', 'No manager yet') : name,
            style: ts(
                size: 16,
                weight: FontWeight.w600,
                color: name.isEmpty ? C.muted : C.cream),
          ),
        ],
      );
}
