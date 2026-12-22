import 'package:flutter/material.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/records.dart';
import '../../widgets/common.dart';
import '../team/player_screen.dart';

/// صفحة أي نادي في الدوري: المدرب، عدد اللاعبين، قيمة الفريق، والقايمة.
/// مفيش تشكيلة ولا خطة ولا تكتيك — دول بتوع نادي المدير بس.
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

    ClubNumbers? numbers;
    for (final r in s.leagueClubs) {
      if (r.clubId == clubId) numbers = r;
    }
    String manager = '';
    for (final m in s.managerRows) {
      if (m.clubId == clubId) manager = ar ? m.managerAr : m.managerEn;
    }

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              ScreenHeader(
                title: club.name(ar),
                subtitle: S.t('${squad.length} لاعب', '${squad.length} players'),
                showBack: true,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Row(
                        children: [
                          ClubBadge(club: club, size: 52),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  club.name(ar),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ts(size: 20, weight: FontWeight.w700),
                                ),
                                if (manager.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.person_outline,
                                        size: 16,
                                        color: C.muted,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          manager,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ts(
                                            size: 15,
                                            weight: FontWeight.w400,
                                            color: C.muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (numbers != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _tile(
                            S.t('لاعبون', 'Players'),
                            '${numbers.squadSize}',
                            Icons.groups_outlined,
                          ),
                          const SizedBox(width: 10),
                          _tile(
                            S.t('قيمة الفريق', 'Squad value'),
                            egpShort(numbers.squadValue),
                            Icons.savings_outlined,
                          ),
                          const SizedBox(width: 10),
                          _tile(
                            S.t('معدل اللاعب', 'Average player'),
                            egpShort(numbers.averagePlayerValue),
                            Icons.trending_up,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        S.t('القايمة', 'Squad'),
                        style: ts(size: 17, weight: FontWeight.w700),
                      ),
                    ),
                    for (final p in squad)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PlayerScreen(player: p),
                          ),
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: C.surface,
                            borderRadius: BorderRadius.circular(10),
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
                                    Text(
                                      ar ? p.ar : p.en,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ts(
                                        size: 16,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      p.posAr,
                                      maxLines: 1,
                                      style: ts(
                                        size: 15,
                                        weight: FontWeight.w400,
                                        color: C.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              RatingPill(rating: p.rating),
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

  Widget _tile(String label, String value, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: C.cardBorder),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: C.accentSoft),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: numStyle(
              size: 15,
              weight: FontWeight.w700,
              color: C.cream,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
        ],
      ),
    ),
  );
}
