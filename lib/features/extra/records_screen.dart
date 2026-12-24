import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/records.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// «الأرقام القياسية»: the league's numbers, all of them read from the matches
/// that were played. Nothing here is estimated and nothing is filled in: a
/// season with no match played shows no numbers at all.
class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final matches = s.leagueMatches;
    if (matches.isEmpty) {
      return PageShell(
        current: 'records',
        title: S.t('الأرقام القياسية', 'League records'),
        body: Center(
          child: Text(S.t('لسه مفيش أرقام', 'No numbers yet'),
              style: ts(size: 16, weight: FontWeight.w600, color: C.muted)),
        ),
      );
    }
    return PageShell(
      current: 'records',
      title: S.t('الأرقام القياسية', 'League records'),
      subtitle: S.t('${matches.length} ${_matchesAr(matches.length)}',
          '${matches.length} matches'),
      cards: [
        UiCard(_scorersCard(s)),
        UiCard(_marksCard(s, matches)),
        UiCard(_bookedCard(s)),
      ],
    );
  }

  // ------------------------------------------------------------- scorers

  Widget _scorersCard(AppState s) {
    final rows = s.leagueTopScorers.take(12).toList();
    return CardBox(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('هدافون', 'Top scorers'),
              note: S.t('توب 12', 'Top 12')),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            _none(S.t('لسه مفيش أهداف', 'No goals yet'))
          else
            for (var i = 0; i < rows.length; i++)
              _playerRow(s, i + 1, rows[i].playerId, rows[i].clubId,
                  '${rows[i].goals}'),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- marks

  Widget _marksCard(AppState s, List<PlayedMatch> matches) {
    final marks = s.leagueMarks;
    LeagueMark? of(String kind) {
      for (final m in marks) {
        if (m.kind == kind) return m;
      }
      return null;
    }

    PlayedMatch? matchOf(LeagueMark? m) {
      if (m == null) return null;
      for (final pm in matches) {
        if (pm.round != m.round) continue;
        switch (m.kind) {
          case 'biggestWin':
            if ((pm.homeGoals - pm.awayGoals).abs() == m.value) return pm;
          case 'highestScoring':
            if (pm.homeGoals + pm.awayGoals == m.value) return pm;
          case 'mostGoals':
            final top = pm.homeGoals > pm.awayGoals ? pm.homeGoals : pm.awayGoals;
            if (top == m.value) return pm;
        }
      }
      return null;
    }

    final biggest = of('biggestWin');
    final wild = of('highestScoring');
    final clean = of('cleanSheets');
    final top = of('topScorer');

    final rows = <Widget>[];
    final bigMatch = matchOf(biggest);
    if (bigMatch != null) {
      rows.add(_matchMark(s, S.t('أكبر فوز', 'Biggest win'), bigMatch));
    }
    final wildMatch = matchOf(wild);
    if (wildMatch != null) {
      rows.add(_matchMark(s, S.t('أغزر ماتش', 'Highest scoring'), wildMatch));
    }
    // the longest run of wins a club has put together, read off its own
    // results in round order
    var bestRun = 0;
    var runClub = -1;
    final byClub = <int, List<PlayedMatch>>{};
    for (final m in matches) {
      byClub.putIfAbsent(m.homeId, () => []).add(m);
      byClub.putIfAbsent(m.awayId, () => []).add(m);
    }
    for (final e in byClub.entries) {
      final list = List<PlayedMatch>.from(e.value)
        ..sort((a, b) => a.round.compareTo(b.round));
      var run = 0;
      for (final m in list) {
        final mine = m.homeId == e.key ? m.homeGoals : m.awayGoals;
        final theirs = m.homeId == e.key ? m.awayGoals : m.homeGoals;
        if (mine > theirs) {
          run++;
          if (run > bestRun) {
            bestRun = run;
            runClub = e.key;
          }
        } else {
          run = 0;
        }
      }
    }
    if (bestRun > 1) {
      rows.add(_clubMark(
        s,
        S.t('أطول سلسلة انتصارات', 'Longest winning run'),
        runClub,
        S.t('$bestRun ${_matchesAr(bestRun)}', '$bestRun matches'),
      ));
    }
    if (clean != null) {
      rows.add(_clubMark(
        s,
        S.t('أطول سلسلة شبكة نظيفة', 'Longest clean-sheet run'),
        clean.clubId,
        S.t('${clean.value} ${_matchesAr(clean.value)}', '${clean.value} matches'),
      ));
    }
    if (top != null && top.playerId != null) {
      rows.add(_playerMark(s, S.t('هداف الموسم', 'Season top scorer'),
          top.playerId!, top.clubId, '${top.value}'));
    }

    return CardBox(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('أرقام الموسم', 'Season numbers')),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            _none(S.t('لسه مفيش أرقام', 'No numbers yet'))
          else
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 16, color: C.rowDivider),
              rows[i],
            ],
        ],
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: ts(size: 15, weight: FontWeight.w500, color: C.muted));

  Widget _matchMark(AppState s, String label, PlayedMatch pm) {
    final home = s.clubById(pm.homeId);
    final away = s.clubById(pm.awayId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 5),
        Row(
          children: [
            ClubBadge(club: home, size: 22),
            const SizedBox(width: 6),
            Expanded(
              child: Text(home?.name(s.arabic) ?? '',
                  style: ts(size: 15, weight: FontWeight.w600)),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${pm.homeGoals}',
                    style: numStyle(size: 16, weight: FontWeight.w800)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Text('-',
                      style: numStyle(size: 15, color: C.muted)),
                ),
                Text('${pm.awayGoals}',
                    style: numStyle(size: 16, weight: FontWeight.w800)),
              ],
            ),
            Expanded(
              child: Text(away?.name(s.arabic) ?? '',
                  textAlign: TextAlign.end,
                  style: ts(size: 15, weight: FontWeight.w600)),
            ),
            const SizedBox(width: 6),
            ClubBadge(club: away, size: 22),
          ],
        ),
      ],
    );
  }

  Widget _clubMark(AppState s, String label, int clubId, String value) {
    final club = s.clubById(clubId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 5),
        Row(
          children: [
            ClubBadge(club: club, size: 22),
            const SizedBox(width: 6),
            Expanded(
              child: Text(club?.name(s.arabic) ?? '',
                  style: ts(size: 15, weight: FontWeight.w600)),
            ),
            Text(value, style: numStyle(size: 16, weight: FontWeight.w800)),
          ],
        ),
      ],
    );
  }

  Widget _playerMark(
      AppState s, String label, String playerId, int clubId, String value) {
    final p = s.playerById(playerId);
    final club = s.clubById(clubId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 5),
        Row(
          children: [
            PlayerAvatar(player: p, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p == null ? '' : (s.arabic ? p.ar : p.en),
                      style: ts(size: 15, weight: FontWeight.w600)),
                  Row(
                    children: [
                      ClubBadge(club: club, size: 16),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(club?.name(s.arabic) ?? '',
                            style: ts(
                                size: 15,
                                weight: FontWeight.w400,
                                color: C.muted)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(value, style: numStyle(size: 16, weight: FontWeight.w800)),
          ],
        ),
      ],
    );
  }

  // -------------------------------------------------------------- booked

  Widget _bookedCard(AppState s) {
    final rows = s.leagueTopBooked.take(12).toList();
    return CardBox(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('أكتر بطاقات', 'Most cards'),
              note: S.t('توب 12', 'Top 12')),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            _none(S.t('لسه مفيش كروت', 'No cards yet'))
          else
            for (var i = 0; i < rows.length; i++)
              _playerRow(
                s,
                i + 1,
                rows[i].playerId,
                rows[i].clubId,
                '',
                yellow: rows[i].yellow,
                red: rows[i].red,
              ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- rows

  Widget _playerRow(
    AppState s,
    int rank,
    String playerId,
    int clubId,
    String value, {
    int yellow = 0,
    int red = 0,
  }) {
    final p = s.playerById(playerId);
    final club = s.clubById(clubId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            child: Text('$rank',
                style: numStyle(size: 15, color: C.faint)),
          ),
          PlayerAvatar(player: p, size: 32),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p == null ? '' : (s.arabic ? p.ar : p.en),
                    style: ts(size: 15, weight: FontWeight.w600)),
                Row(
                  children: [
                    ClubBadge(club: club, size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(club?.name(s.arabic) ?? '',
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (yellow > 0 || red > 0)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (yellow > 0) ...[
                  _card(const Color(0xFFF2C230), yellow),
                  const SizedBox(width: 5),
                ],
                if (red > 0) _card(C.red, red),
              ],
            )
          else
            Text(value, style: numStyle(size: 17, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _card(Color color, int n) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 15,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 4),
          Text('$n', style: numStyle(size: 16, weight: FontWeight.w800)),
        ],
      );

  Widget _none(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(text,
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
      );
}

/// Arabic match count: 1 ماتش، 2 ماتشين، 3-10 ماتشات، 11+ ماتش.
String _matchesAr(int n) {
  if (n == 1) return 'ماتش';
  if (n == 2) return 'ماتشين';
  if (n >= 3 && n <= 10) return 'ماتشات';
  return 'ماتش';
}
