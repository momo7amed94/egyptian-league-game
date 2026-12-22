import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../extra/missions_screen.dart';
import '../market/scout_screen.dart';
import '../team/formation_screen.dart';
import '../team/training_screen.dart';
import '../team/team_screen.dart';
import '../team/player_sheet.dart';
import 'package:egypt_engine/engine.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    final ranked = List<Club>.from(s.clubs)
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              BrandHeader(
                kicker: s.inPrep
                    ? S.t(
                        'فترة إعداد · فاضل ${s.prepDaysLeft} ${s.prepDaysLeft == 1 ? 'يوم' : 'أيام'}',
                        'Pre-season · ${s.prepDaysLeft} ${s.prepDaysLeft == 1 ? 'day' : 'days'} to go')
                    : S.t('الجولة ${s.currentRound}', 'Round ${s.currentRound}'),
                
                showBack: false,
              ),
              if (s.roundAwaitingFirstOpen)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: CardBox(
                    child: Row(
                      children: [
                        Icon(
                            Icons.hourglass_bottom,
                            size: 20,
                            color: C.accentSoft),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            S.t('نتيجة الجولة لسه ماوصلتش من السيرفر.',
                                'The round result has not arrived from the server yet.'),
                            style: ts(
                                size: 15, weight: FontWeight.w400, color: C.cream),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    ClubBadge(club: club, size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(club.name(s.arabic),
                              style: ts(size: 22, weight: FontWeight.w700)),
                          Text(
                            S.t('متوسط التقييم ${rating1(club.rating)} · ${club.players.length} لاعب',
                                'Avg rating ${rating1(club.rating)} · ${club.players.length} players'),
                            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // "What needs me now": the first thing on the page, so a new
              // manager never has to guess what the game expects next.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _nowCard(context, club),
              ),
              if (s.seasonOver)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: CardBox(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
              if (s.inPrep)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: CardBox(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.hourglass_top,
                            size: 20, color: C.accentSoft),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  S.t(
                                      'فترة إعداد · فاضل ${s.prepDaysLeft} ${s.prepDaysLeft == 1 ? 'يوم' : 'أيام'}',
                                      'Pre-season · ${s.prepDaysLeft} ${s.prepDaysLeft == 1 ? 'day' : 'days'} to go'),
                                  style: ts(size: 17, weight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(
                                  S.t(
                                      'أول جولة ${_dayName(s.nextKickoff)} الساعة 9 مساءً',
                                      'Round 1 ${_dayName(s.nextKickoff)} at 9 PM'),
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const MissionsScreen())),
                  child: CardBox(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.emoji_events_outlined,
                            size: 22, color: C.accentSoft),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(S.t('المهام والمكافآت', 'Missions & rewards'),
                                  style: ts(size: 17, weight: FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text(
                                  s.claimableRewards > 0
                                      ? S.t(
                                          rewardsReadyAr(s.claimableRewards),
                                          '${s.claimableRewards} reward${s.claimableRewards == 1 ? '' : 's'} ready')
                                      : S.t('إنجازات ومهام بفلوس تدخل رصيدك',
                                          'Missions and achievements that pay'),
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_left, size: 20, color: C.faint),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        s.playedRounds == 0
                            ? S.t('موسم جديد مع ${club.name(s.arabic)}',
                                'A new season with ${club.name(s.arabic)}')
                            : S.t('الجولة ${s.currentRound} · ${club.name(s.arabic)}',
                                'Round ${s.currentRound} · ${club.name(s.arabic)}'),
                        style: titleStyle(size: 30)),
                    const SizedBox(height: 8),
                    Text(
                      s.playedRounds == 0
                          ? S.t(
                              'الموسم لسه ما بدأش. جهّز فريقك قبل أول جولة.',
                              'The season has not started. Get your team ready.')
                          : S.t(
                              'فريقك في المركز ${s.rankOf(club.id)} من ${s.clubs.length} بعد ${s.playedRounds} ${s.playedRounds >= 3 && s.playedRounds <= 10 ? 'جولات' : 'جولة'}.',
                              'You are ${s.rankOf(club.id)} of ${s.clubs.length} after ${s.playedRounds} rounds.'),
                      style: ts(size: 16, weight: FontWeight.w400, color: C.muted, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CardBox(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Row(
                    children: [
                      _stat('${_tableRow(s)?.points ?? 0}', S.t('النقاط', 'Points')),
                      _divider(),
                      _stat('${_tableRow(s)?.gd ?? 0}', S.t('فارق الأهداف', 'Goal diff')),
                      _divider(),
                      _stat(s.playedRounds == 0 ? '—' : '${s.rankOf(club.id)}',
                          S.t('الترتيب', 'Position')),
                    ],
                  ),
                ),
              ),
              const SectionTitle(
                'ماتشك الجاي',
                note: 'ماتش واحد في اليوم',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _nextMatch(context),
              ),
              SectionTitle(
                S.t('فهرس الأندية', 'Club index'),
                note: S.t('قوة الأندية · متوسط تقييم القايمة',
                    'Club strength · squad average rating'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CardBox(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (var i = 0; i < ranked.length; i++) _row(context, ranked[i], i + 1),
                    ],
                  ),
                ),
              ),
              SectionTitle(
                S.t('ماتشات الجولة ${s.currentRound}', 'Round ${s.currentRound}'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CardBox(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                  child: Column(
                    children: [
                      for (final f in s.roundFixtures.take(5)) _fixtureRow(context, f),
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

  Widget _nextMatch(BuildContext context) {
    final s = AppState.I;
    final f = s.myFixture;
    if (f == null) {
      return EmptyNote(
        text: S.t('مفيش ماتش مجدول ليك في الجولة دي',
            'No fixture for you in this round'),
      );
    }
    final ar = s.arabic;
    final home = s.clubById(f.homeId);
    final away = s.clubById(f.awayId);
    final r = s.resultFor(f);
    return CardBox(
      child: Column(
        children: [
          Text(S.t('الجولة ${f.round} · 2026/2027', 'Round ${f.round} · 2026/2027'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _teamCol(home, ar)),
              Column(
                children: [
                  r == null
                      ? Text(S.t('×', 'vs'),
                          style: ts(size: 22, weight: FontWeight.w900, color: C.muted))
                      : Text('${r.homeGoals} - ${r.awayGoals}',
                          style: ts(size: 28, weight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(r == null ? S.t('لسه', 'Soon') : S.t('انتهت', 'FT'),
                      style: ts(
                          size: 15,
                          weight: FontWeight.w600,
                          color: r == null ? C.muted : C.green)),
                ],
              ),
              Expanded(child: _teamCol(away, ar)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _teamCol(Club? c, bool ar) {
    return Column(
      children: [
        ClubBadge(club: c, size: 48),
        const SizedBox(height: 8),
        Text(c?.name(ar) ?? '',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ts(size: 15, weight: FontWeight.w700, height: 1.2)),
      ],
    );
  }

  Widget _fixtureRow(BuildContext context, Fixture f) {
    final s = AppState.I;
    final ar = s.arabic;
    final home = s.clubById(f.homeId);
    final away = s.clubById(f.awayId);
    final r = s.resultFor(f);
    final mine = s.club;
    final isMine = mine != null && (f.homeId == mine.id || f.awayId == mine.id);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: C.line.withValues(alpha: 0.6))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(home?.name(ar) ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: ts(
                          size: 15,
                          weight: isMine ? FontWeight.w700 : FontWeight.w600)),
                ),
                const SizedBox(width: 6),
                ClubBadge(club: home, size: 22),
              ],
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(r == null ? '×' : '${r.homeGoals} - ${r.awayGoals}',
                textAlign: TextAlign.center,
                style: ts(size: 15, weight: FontWeight.w900)),
          ),
          Expanded(
            child: Row(
              children: [
                ClubBadge(club: away, size: 22),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(away?.name(ar) ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                          size: 15,
                          weight: isMine ? FontWeight.w700 : FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _nowCard(BuildContext context, Club club) {
    final s = AppState.I;
    final rows = <({IconData icon, String text, Widget screen})>[];
    final missing = 11 - s.startingXI.length;
    if (missing > 0) {
      rows.add((
        icon: Icons.groups_outlined,
        text: S.t('التشكيلة ناقصة $missing لاعب', 'The lineup is missing $missing players'),
        screen: const FormationScreen(),
      ));
    }
    if (s.readyTrainingCount > 0) {
      rows.add((
        icon: Icons.fitness_center,
        text: S.t('${s.readyTrainingCount} تدريب خلص ومستني', '${s.readyTrainingCount} training sessions ready'),
        screen: const TrainingScreen(),
      ));
    }
    if (s.claimableRewards > 0) {
      rows.add((
        icon: Icons.emoji_events_outlined,
        text: S.t('${s.claimableRewards} مكافأة مستنية', '${s.claimableRewards} rewards waiting'),
        screen: const MissionsScreen(),
      ));
    }
    if (s.scoutReady) {
      rows.add((
        icon: Icons.search,
        text: S.t('السكاوت رجع بتقريره', 'Your scout report is back'),
        screen: const ScoutScreen(),
      ));
    }
    final hurt = club.players.where((p) => s.injured(p.id)).length;
    if (hurt > 0) {
      rows.add((
        icon: Icons.healing,
        text: S.t('$hurt لاعب مصاب', '$hurt players injured'),
        screen: const TeamScreen(),
      ));
    }

    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(S.t('اعمل إيه دلوقتي', 'What to do now'),
                  style: ts(size: 18, weight: FontWeight.w700)),
              const Spacer(),
              Text(
                rows.isEmpty
                    ? S.t('كله تمام', 'All clear')
                    : S.t('${rows.length} حاجة', '${rows.length} things'),
                style: ts(
                    size: 15,
                    weight: FontWeight.w400,
                    color: rows.isEmpty ? C.muted : C.accentSoft),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            Text(
              S.t('مفيش حاجة مستنياك. تقدر تتفرج على السوق أو تظبط خطة الماتش.',
                  'Nothing is waiting. Look at the market or set your match plan.'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.4),
            ),
          for (final r in rows)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => r.screen)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Icon(r.icon, size: 20, color: C.accentSoft),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 16, weight: FontWeight.w600),
                      ),
                    ),
                    const Icon(Icons.chevron_left, size: 20, color: C.faint),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stat(String v, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(v, style: ts(size: 30, weight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 42, color: C.line);

  Widget _row(BuildContext context, Club c, int rank) {
    return InkWell(
      onTap: () => showClubSheet(context, c),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text('$rank',
                  style: ts(size: 15, weight: FontWeight.w700, color: C.muted)),
            ),
            ClubBadge(club: c, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text(c.name(AppState.I.arabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 16, weight: FontWeight.w600)),
            ),
            Text(rating1(c.rating),
                style: ts(size: 16, weight: FontWeight.w700, color: C.accentSoft)),
          ],
        ),
      ),
    );
  }
}

String _dayName(DateTime d) {
  const ar = [
    'الأحد',
    'الاتنين',
    'التلات',
    'الأربع',
    'الخميس',
    'الجمعة',
    'السبت'
  ];
  const en = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday'
  ];
  return S.t('يوم ${ar[d.weekday % 7]}', en[d.weekday % 7]);
}

LeagueRow? _tableRow(AppState s) {
  final c = s.club;
  if (c == null) return null;
  for (final r in s.table) {
    if (r.clubId == c.id) return r;
  }
  return null;
}
