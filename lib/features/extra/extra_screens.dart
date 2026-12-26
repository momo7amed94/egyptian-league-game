import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

String _groupInt(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

int _clubValue(Club c) =>
    c.players.fold<int>(0, (a, p) => a + AppState.I.marketValue(p));

/// 12 — club value
class ClubValueScreen extends StatelessWidget {
  const ClubValueScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = [...s.clubs]
      ..sort((a, b) => _clubValue(b).compareTo(_clubValue(a)));
    final total = rows.fold<int>(0, (a, c) => a + _clubValue(c));
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('قيمة كل فريق', 'Squad value'),
                subtitle: S.t(
                  'القيمة السوقية للقايمة',
                  'Market value of each squad',
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            S.t('إجمالي قيمة اللاعبين', 'Total squad value'),
                            style: ts(size: 17, weight: FontWeight.w700),
                          ),
                          Text(
                            egp(total),
                            style: numStyle(
                              size: 20,
                              color: C.accentSoft,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < rows.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CardBox(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 26,
                                child: Text(
                                  '${i + 1}',
                                  style: numStyle(size: 15, color: C.muted),
                                ),
                              ),
                              ClubBadge(club: rows[i], size: 22),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 108,
                                child: Text(
                                  rows[i].name(ar),
                                  maxLines: 2,
                                  style: ts(size: 15, weight: FontWeight.w600),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                egp(_clubValue(rows[i])),
                                style: numStyle(
                                  size: 16,
                                  weight: FontWeight.w700,
                                ),
                              ),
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
}

class SquadSizeScreen extends StatelessWidget {
  const SquadSizeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = [...s.clubs]
      ..sort((a, b) => b.players.length.compareTo(a.players.length));
    final total = rows.fold<int>(0, (a, c) => a + c.players.length);
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('حجم القوايم', 'Squad sizes'),
                subtitle: S.t(
                  '$total لاعب في الدوري',
                  '$total players in the league',
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final c = rows[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CardBox(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            ClubBadge(club: c, size: 22),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 108,
                              child: Text(
                                c.name(ar),
                                maxLines: 2,
                                style: ts(size: 15, weight: FontWeight.w600),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${c.players.length}',
                              style: numStyle(
                                size: 16,
                                weight: FontWeight.w700,
                                color: C.accentSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 13 — competitiveness
class CompetitivenessScreen extends StatelessWidget {
  const CompetitivenessScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = [...s.clubs]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final top = rows.first.rating ?? 1;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('مؤشر التنافسية', 'Competitiveness'),
                subtitle: S.t(
                  'الأندية بترتيب قوة قوايمها',
                  'Clubs ranked by squad strength',
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final c = rows[i];
                    final r = c.rating ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CardBox(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ClubBadge(club: c, size: 22),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 108,
                                  child: Text(
                                    c.name(ar),
                                    maxLines: 2,
                                    style: ts(
                                      size: 15,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  r.toStringAsFixed(1),
                                  style: numStyle(
                                    size: 16,
                                    weight: FontWeight.w700,
                                    color: C.accentSoft,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (r / top).clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: C.line,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  C.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    final value = club == null ? 0 : _clubValue(club);
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => _build(context, s, club, value),
    );
  }

  Widget _build(BuildContext context, AppState s, Club? club, int value) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('المالية', 'Finances'),
                subtitleWidget: club == null
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClubBadge(club: club, size: 18),
                          const SizedBox(width: 6),
                          Text(club.name(s.arabic),
                              style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted)),
                        ],
                      ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Column(
                        children: [
                          _row(S.t('الخزينة', 'Balance'), egp(s.budget)),
                          const Divider(height: 20, color: C.line),
                          _row(S.t('قيمة القايمة', 'Squad value'), egp(value)),
                          const Divider(height: 20, color: C.line),
                          _row(
                            S.t('دخل التذاكر في الموسم', 'Season gate income'),
                            egp(s.seasonIncome),
                          ),
                          const Divider(height: 20, color: C.line),
                          _row(
                            S.t('الرعاية في الموسم', 'Season sponsorship'),
                            egp(s.seasonSponsor),
                          ),
                          const Divider(height: 20, color: C.line),
                          _row(
                            S.t('المرتبات المدفوعة', 'Wages paid'),
                            egp(s.seasonWages),
                          ),
                          const Divider(height: 20, color: C.line),
                          _row(
                            S.t('مكافآت الكأس', 'Cup money'),
                            egp(s.cupMoneyThisSeason),
                          ),
                          if (s.lastSeasonBonus > 0) ...[
                            const Divider(height: 20, color: C.line),
                            _row(
                              S.t('بونص آخر الموسم', 'Last season bonus'),
                              egp(s.lastSeasonBonus),
                            ),
                          ],
                          const Divider(height: 20, color: C.line),
                          _row(
                            S.t('صافي الموسم', 'Season net'),
                            egpSigned(
                              s.seasonIncome +
                                  s.seasonSponsor +
                                  s.cupMoneyThisSeason +
                                  s.lastSeasonBonus -
                                  s.seasonWages,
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
                          Text(
                            S.t('كل جولة', 'Every round'),
                            style: ts(size: 17, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          _line(
                            S.t('دخل ماتش على أرضك', 'Home gate'),
                            egpSigned(s.lastMatchIncome),
                          ),
                          _line(
                            S.t('رعاية', 'Sponsorship'),
                            egpSigned(s.sponsorIncome),
                          ),
                          _line(
                            S.t('مرتبات اللاعيبة', 'Player wages'),
                            egpSigned(-s.roundWages),
                          ),
                          const Divider(height: 20, color: C.line),
                          _row(
                            S.t('صافي الجولة', 'Round net'),
                            egpSigned(
                              s.lastMatchIncome +
                                  s.sponsorIncome -
                                  s.roundWages,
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
                          Text(
                            S.t('حساب التوفير', 'Savings account'),
                            style: ts(size: 17, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                S.t('الرصيد', 'Balance'),
                                style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                money(s.savings),
                                style: numStyle(size: 18, color: C.accentSoft),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            S.t(
                              'بيكسب 2٪ بعد كل ماتش. فايدته الموسم ده: ${money(s.savingsEarned)}',
                              'Earns 2% after every match. This season: ${money(s.savingsEarned)}',
                            ),
                            style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: GoldButton(
                                  label: S.t('حوّل مليون', 'Deposit 1M'),
                                  onTap: () => s.depositSavings(1000000),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GoldButton(
                                  label: S.t('اسحب الكل', 'Withdraw all'),
                                  onTap: () => s.withdrawSavings(s.savings),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.t('الإيراد والمصروف', 'Income and spending'),
                            style: ts(size: 17, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 12),
                          _bar(
                            S.t('الرعاية', 'Sponsorship'),
                            s.seasonIncome + s.seasonSponsor + s.seasonWages ==
                                    0
                                ? 0
                                : s.seasonSponsor /
                                      (s.seasonIncome +
                                          s.seasonSponsor +
                                          s.seasonWages),
                          ),
                          _bar(
                            S.t('دخل التذاكر', 'Gate income'),
                            s.seasonIncome + s.seasonSponsor + s.seasonWages ==
                                    0
                                ? 0
                                : s.seasonIncome /
                                      (s.seasonIncome +
                                          s.seasonSponsor +
                                          s.seasonWages),
                          ),
                          _bar(
                            S.t('المرتبات', 'Wages'),
                            s.seasonIncome + s.seasonSponsor + s.seasonWages ==
                                    0
                                ? 0
                                : s.seasonWages /
                                      (s.seasonIncome +
                                          s.seasonSponsor +
                                          s.seasonWages),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            S.t(
                              'النسب من إجمالي اللي دخل وخرج في الموسم.',
                              'Share of the money in and out this season.',
                            ),
                            style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted,
                            ),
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

  Widget _bar(String k, double v) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: ts(size: 15, weight: FontWeight.w600)),
            Text(
              pct(v * 100),
              style: numStyle(
                size: 15,
                weight: FontWeight.w600,
                color: C.accentSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: v,
            minHeight: 6,
            backgroundColor: C.line,
            valueColor: const AlwaysStoppedAnimation<Color>(C.accent),
          ),
        ),
      ],
    ),
  );

  Widget _row(String k, String v) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(k, style: ts(size: 16, weight: FontWeight.w600)),
      Text(
        v,
        textDirection: TextDirection.ltr,
        style: numStyle(size: 17, weight: FontWeight.w700, color: C.accentSoft),
      ),
    ],
  );

  Widget _line(String k, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          k,
          style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
        ),
        Text(
          v,
          textDirection: TextDirection.ltr,
          style: numStyle(size: 15, weight: FontWeight.w600),
        ),
      ],
    ),
  );
}

/// 24 — news
class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final top = [...s.clubs]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final gap = ((top[0].rating ?? 0) - (top[1].rating ?? 0)).toStringAsFixed(
      1,
    );
    // The paper writes what actually happened: the last round's results, the
    // biggest win, the man on top of the scoring list, and where the table
    // stands. Nothing here is a fixed headline.
    final items = <(String, String, Club?, Widget?)>[];
    final played = s.results.entries.toList();
    if (played.isEmpty) {
      items.add((
        S.t('الموسم لسه ما بدأش', 'The season has not started'),
        S.t(
          'أول جولة لسه قدام. الجورنال هيكتب النتايج أول ما الكورة تتدحرج.',
          'The first round is still ahead. The paper writes once the ball rolls.',
        ),
        null,
        null,
      ));
    } else {
      // the last round that was played
      final lastRound = s.schedule
          .where((f) => s.results.containsKey(f.id))
          .map((f) => f.round)
          .fold<int>(0, (a, b) => a > b ? a : b);
      final last = s.schedule
          .where((f) => f.round == lastRound && s.results.containsKey(f.id))
          .toList();
      var bigLine = '';
      var bigGap = -1;
      Club? bigClub;
      Club? bigWinnerClub;
      Club? bigLoserClub;
      var bigHigh = 0;
      var bigLow = 0;
      for (final f in last) {
        final r = s.results[f.id]!;
        final gapGoals = (r.homeGoals - r.awayGoals).abs();
        if (gapGoals > bigGap) {
          bigGap = gapGoals;
          final winner = r.homeGoals > r.awayGoals ? f.homeId : f.awayId;
          final loser = r.homeGoals > r.awayGoals ? f.awayId : f.homeId;
          final high = r.homeGoals > r.awayGoals ? r.homeGoals : r.awayGoals;
          final low = r.homeGoals > r.awayGoals ? r.awayGoals : r.homeGoals;
          bigClub = s.clubById(winner);
          bigWinnerClub = s.clubById(winner);
          bigLoserClub = s.clubById(loser);
          bigHigh = high;
          bigLow = low;
          bigLine = S.t(
            '${s.clubById(winner)?.name(true) ?? ''} $high-$low ${s.clubById(loser)?.name(true) ?? ''}',
            '${s.clubById(winner)?.name(false) ?? ''} $high-$low ${s.clubById(loser)?.name(false) ?? ''}',
          );
        }
      }
      items.add((
        S.t('الجولة $lastRound خلصت', 'Round $lastRound is done'),
        S.t(
          '${arMatch(last.length)} اتلعبت. أكبر نتيجة:',
          '${last.length} matches played. Biggest score:',
        ),
        null,
        bigWinnerClub == null
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClubBadge(club: bigWinnerClub, size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(bigWinnerClub.name(ar),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15, weight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 8),
                  Text('\u2066$bigHigh-$bigLow\u2069',
                      style: numStyle(
                          size: 15,
                          weight: FontWeight.w800,
                          color: C.accentSoft)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(bigLoserClub?.name(ar) ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15, weight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 6),
                  ClubBadge(club: bigLoserClub, size: 20),
                ],
              ),
      ));
      // the man on top of the scoring list
      final scorers = s.playerGoals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      if (scorers.isNotEmpty) {
        final top = s.playerById(scorers.first.key);
        if (top != null) {
          items.add((
            S.t('${top.ar} على قمة الهدافين', '${top.en} leads the scorers'),
            S.t(
              '${scorers.first.value} هدف، وأقرب واحد وراه ${scorers.length > 1 ? scorers[1].value : 0}.',
              '${scorers.first.value} goals, the next man on ${scorers.length > 1 ? scorers[1].value : 0}.',
            ),
            s.clubOfPlayer(top.id),
            null,
          ));
        }
      }
      // the table
      final table = s.table;
      if (table.length >= 2) {
        final leader = s.clubById(table.first.clubId);
        items.add((
          S.t(
            '${leader?.name(ar) ?? ''} في القمة',
            '${leader?.name(false) ?? ''} lead the table',
          ),
          S.t(
            '${table.first.points} نقطة بعد ${table.first.played} ماتش.',
            '${table.first.points} points from ${table.first.played} matches.',
          ),
          leader,
          null,
        ));
      }
    }
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('الأخبار', 'News'),
                subtitle: S.t(
                  'جورنال الموسم قبل أول صافرة',
                  'Season paper before the first whistle',
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (items[i].$3 != null) ...[
                              ClubBadge(club: items[i].$3, size: 22),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                items[i].$1,
                                style: ts(
                                  size: 17,
                                  weight: FontWeight.w700,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          items[i].$2,
                          style: ts(
                            size: 15,
                            weight: FontWeight.w400,
                            color: C.muted,
                            height: 1.5,
                          ),
                        ),
                        if (items[i].$4 != null) ...[
                          const SizedBox(height: 6),
                          items[i].$4!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 29 — stadium (working system: capacity, pitch, training ground)
class StadiumScreen extends StatelessWidget {
  const StadiumScreen({super.key});

  Future<void> _renameStadium(BuildContext context) async {
    final s = AppState.I;
    final ctrl = TextEditingController(text: s.stadiumTitle(s.arabic));
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(S.t('اسم الاستاد', 'Stadium name'), style: ts(size: 17)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 40,
          style: ts(size: 16),
          decoration: InputDecoration(
            counterStyle: ts(size: 15, color: C.muted),
            hintText: S.t('اكتب الاسم', 'Type a name'),
            hintStyle: ts(size: 16, color: C.muted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              S.t('إلغاء', 'Cancel'),
              style: ts(size: 15, color: C.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: Text(
              S.t('حفظ', 'Save'),
              style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft),
            ),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) s.setStadiumName(name);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final club = s.club;
        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: Column(
                children: [
                  ScreenHeader(
                    title: S.t('الاستاد والمرافق', 'Stadium and facilities'),
                    subtitle: s.stadiumTitle(s.arabic),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.stadiumTitle(s.arabic),
                                      style: ts(
                                        size: 18,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _renameStadium(context),
                                    child: Text(
                                      S.t('تغيير', 'Rename'),
                                      style: ts(
                                        size: 15,
                                        weight: FontWeight.w600,
                                        color: C.accentSoft,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                S.t('السعة', 'Capacity'),
                                style: ts(size: 16, weight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _groupInt(s.stadiumCapacity),
                                style: numStyle(
                                  size: 28,
                                  weight: FontWeight.w700,
                                  color: C.accentSoft,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                S.t(
                                  'دخل الماتش الجاي على أرضك: ${egp(s.homeMatchIncome())}',
                                  'Next home gate: ${egp(s.homeMatchIncome())}',
                                ),
                                style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted,
                                ),
                              ),
                              if (s.capacityBuildDays > 0)
                                Text(
                                  S.t(
                                    'المدرجات مقفولة لحد ما البناء يخلص (${s.capacityBuildDays} يوم) — مفيش دخل تذاكر',
                                    'Stands closed while building (${s.capacityBuildDays} day) — no gate money',
                                  ),
                                  style: ts(
                                    size: 15,
                                    weight: FontWeight.w400,
                                    color: C.red,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _facility(
                          context,
                          kind: 'capacity',
                          title: S.t('المدرجات', 'Stands'),
                          effect: S.t(
                            '+8,000 مقعد ودخل تذاكر أعلى',
                            '+8,000 seats, more gate money',
                          ),
                          days: s.capacityBuildDays,
                        ),
                        _facility(
                          context,
                          kind: 'pitch',
                          title: S.t('أرضية الملعب', 'Pitch'),
                          effect: S.t(
                            'أفضلية الأرض دلوقتي ${pct(s.pitchHomeBoost * 100)} — كل مستوى \u2066+2%\u2069',
                            'Home edge ${pct(s.pitchHomeBoost * 100)} — \u2066+2%\u2069 per level',
                          ),
                          days: s.pitchBuildDays,
                        ),
                        _facility(
                          context,
                          kind: 'training',
                          title: S.t('ملاعب التدريب', 'Training ground'),
                          effect: S.t(
                            'جودة التدريب ${pct((s.trainingQuality - 1) * 100)} أعلى — 10٪ / 25٪ / 50٪ بالمستوى',
                            'Training quality ${pct((s.trainingQuality - 1) * 100)} higher — 10% / 25% / 50% by level',
                          ),
                          days: s.trainingBuildDays,
                        ),
                        const SizedBox(height: 6),
                        CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                S.t('الحساب', 'The books'),
                                style: ts(size: 16, weight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              _kv(
                                S.t('رصيد النادي', 'Club balance'),
                                egp(s.budget),
                              ),
                              _kv(
                                S.t(
                                  'دخل الموسم من التذاكر',
                                  'Season gate income',
                                ),
                                egp(s.seasonIncome),
                              ),
                              _kv(
                                S.t('آخر ماتش على أرضك', 'Last home gate'),
                                egp(s.lastMatchIncome),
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
      },
    );
  }

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            k,
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
        ),
        Text(v, style: numStyle(size: 16, weight: FontWeight.w600)),
      ],
    ),
  );

  Widget _facility(
    BuildContext context, {
    required String kind,
    required String title,
    required String effect,
    required int days,
  }) {
    final s = AppState.I;
    final level = s.levelOf(kind);
    final maxed = level >= 3;
    final building = days > 0;
    final cost = maxed ? 0 : s.costOf(kind);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: ts(size: 16, weight: FontWeight.w700),
                  ),
                ),
                Text(
                  S.t('مستوى $level من 3', 'Level $level of 3'),
                  style: ts(
                    size: 15,
                    weight: FontWeight.w600,
                    color: C.accentSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              effect,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    maxed
                        ? S.t('وصل لأقصى مستوى', 'Fully upgraded')
                        : building
                        ? S.t(
                            'قيد الإنشاء — فاضل $days يوم',
                            'Building — $days day left',
                          )
                        : S.t('التكلفة ${egp(cost)}', 'Costs ${egp(cost)}'),
                    style: ts(
                      size: 15,
                      weight: FontWeight.w600,
                      color: building ? C.muted : C.cream,
                    ),
                  ),
                ),
                if (!maxed && !building)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final err = s.startUpgrade(kind);
                      final msg = switch (err) {
                        'MONEY' => S.t('الرصيد مش كفاية', 'Not enough money'),
                        'BUSY' => S.t(
                          'فيه بناء شغال — استنى يخلص',
                          'One build at a time — wait for it',
                        ),
                        'MAX' => S.t('وصل لأقصى مستوى', 'Fully upgraded'),
                        _ => S.t('بدأ البناء', 'Building started'),
                      };
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(msg),
                          backgroundColor: C.surface2,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: s.canUpgrade(kind) ? C.selected : C.surface2,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: s.canUpgrade(kind) ? C.accent : C.line,
                        ),
                      ),
                      child: Text(
                        S.t('طوّر', 'Upgrade'),
                        style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: s.canUpgrade(kind) ? C.accentSoft : C.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
