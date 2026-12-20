import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import 'package:egypt_engine/missions.dart';
import '../../widgets/common.dart';
import '../settings/settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final club = s.club;
    final played = s.results.length;
    var wins = 0;
    var draws = 0;
    var losses = 0;
    for (final r in s.results.values) {
      final mineHome = r.homeId == club?.id;
      final mineAway = r.awayId == club?.id;
      if (!mineHome && !mineAway) continue;
      final mine = mineHome ? r.homeGoals : r.awayGoals;
      final theirs = mineHome ? r.awayGoals : r.homeGoals;
      if (mine > theirs) {
        wins++;
      } else if (mine < theirs) {
        losses++;
      } else {
        draws++;
      }
    }
    final myMatches = wins + draws + losses;
    final rank = club == null ? 0 : s.rankOf(club.id);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('الملف الشخصي', 'Profile'),
                subtitle: S.t('مدير الفريق', 'Team manager'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const LangToggle(),
                    const SizedBox(width: 6),
                    RoundIconButton(
                      icon: Icons.settings_outlined,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SettingsScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Row(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: C.accent.withValues(alpha: 0.16),
                              border: Border.all(color: C.accent),
                            ),
                            child: Text(
                              (s.user?.name ?? '?').isEmpty
                                  ? '?'
                                  : takeChars(s.user!.name, 1),
                              style: ts(size: 26, weight: FontWeight.w900, color: C.accentSoft),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.user?.name ?? '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ts(size: 22, weight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                if ((s.user?.email ?? '').contains('@'))
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(s.user!.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                                  ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    ClubBadge(club: club, size: 22),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(club?.name(ar) ?? '—',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ts(size: 15, weight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('السجل', 'Record'),
                              style: ts(size: 19, weight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _stat('$myMatches', S.t('ماتشات', 'Matches')),
                              _stat('$wins', S.t('فوز', 'Wins')),
                              _stat('$draws', S.t('تعادل', 'Draws')),
                              _stat('$losses', S.t('خسارة', 'Losses')),
                              _stat(rank == 0 ? '—' : '$rank', S.t('الترتيب', 'Rank')),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('النادي', 'Club'),
                              style: ts(size: 19, weight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _stat(rating1(club?.rating), S.t('تقييم القايمة', 'Squad rating')),
                              _stat('${club?.players.length ?? 0}', S.t('لاعبين', 'Players')),
                              _stat(rating1(s.xiAverage), S.t('تقييم التشكيل', 'XI rating')),
                              _stat(s.tactic == 'attacking'
                                      ? S.t('هجومي', 'Attacking')
                                      : s.tactic == 'defensive'
                                          ? S.t('دفاعي', 'Defensive')
                                          : S.t('متوازن', 'Balanced'),
                                  S.t('الخطة', 'Tactic')),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(S.t('الإنجازات', 'Achievements'),
                                  style: ts(size: 19, weight: FontWeight.w700)),
                              const Spacer(),
                              Text(
                                  '\u2066${_achievementsDone(s)}/${_achievementCount(s)}\u2069',
                                  style: numStyle(
                                      size: 16, color: C.accentSoft)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _ach(S.t('الماتشات', 'Matches'),
                                  s.missionStats.played, 34),
                              _ach(S.t('الانتصارات', 'Wins'),
                                  s.missionStats.wins, 20),
                              _ach(S.t('الأهداف', 'Goals'),
                                  s.missionStats.goalsFor, 50),
                              _ach(S.t('السوق', 'Market'),
                                  s.missionStats.bought, 5),
                            ],
                          ),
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

  Widget _stat(String v, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(v,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 20, weight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: ts(
                  size: 15,
                  height: 1.2,
                  weight: FontWeight.w400,
                  color: C.muted)),
        ],
      ),
    );
  }

  int _achievementCount(AppState s) =>
      s.missions.where((m) => m.def.group == MissionGroup.achievement).length;

  int _achievementsDone(AppState s) => s.missions
      .where((m) => m.def.group == MissionGroup.achievement && m.done)
      .length;

  Widget _ach(String label, int value, int target) {
    final done = value >= target;
    final shown = value > target ? target : value;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: C.surface2.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.line),
        ),
        child: Column(
          children: [
            Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18, color: done ? C.green : C.muted),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 15, weight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text('\u2066$shown/$target\u2069',
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          ],
        ),
      ),
    );
  }
}
