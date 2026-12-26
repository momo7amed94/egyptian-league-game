import 'package:flutter/material.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/records.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import '../team/player_screen.dart';
import '../league/club_page_screen.dart';

/// The league block: a row of tabs across the top — the table, the managers,
/// squad value, scorers, assists, the best attackers, ratings, the runs clubs
/// are on, goals and cards, and the season's own numbers.
///
/// Every figure is read from the season's played matches, so it moves as the
/// league moves. Every row opens the player or the club it names.
class LeagueTabs extends StatefulWidget {
  final bool compact;
  /// How many table rows the compact card shows.
  final int rows;
  /// Opens on this tab instead of the table.
  final int? initialTab;
  const LeagueTabs(
      {super.key, this.compact = false, this.rows = 3, this.initialTab});

  @override
  State<LeagueTabs> createState() => _LeagueTabsState();
}

class _LeagueTabsState extends State<LeagueTabs> {
  int _tab = 0;
  final ScrollController _bar = ScrollController();

  @override
  void initState() {
    super.initState();
    // Screenshot builds open a named tab.
    final want = widget.initialTab ??
        int.tryParse(Uri.base.queryParameters['ltab'] ?? '');
    if (want != null && want >= 0 && want < 10) _tab = want;
  }

  List<String> _labels() => [
        S.t('جدول الدوري', 'Table'),
        S.t('قائمة المديرين', 'Managers'),
        S.t('قيمة الفريق', 'Squad value'),
        S.t('الهدافون', 'Scorers'),
        S.t('صناعة الأهداف', 'Assists'),
        S.t('أفضل مهاجمين', 'Contributors'),
        S.t('أعلى تقييمات', 'Ratings'),
        S.t('السلسلات', 'Streaks'),
        S.t('أهداف', 'Goals'),
        S.t('الإحصائيات', 'Numbers'),
      ];

  @override
  void dispose() {
    _bar.dispose();
    super.dispose();
  }

  void _openPlayer(Player p) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => PlayerScreen(player: p)));

  void _openClub(int id) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ClubPageScreen(clubId: id)));

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final labels = _labels();
    return CardBox(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Column(
        children: [
          SizedBox(
            height: 34,
            child: ListView.separated(
              controller: _bar,
              scrollDirection: Axis.horizontal,
              itemCount: labels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) => _tabChip(labels[i], i == _tab, () {
                setState(() => _tab = i);
              }),
            ),
          ),
          const SizedBox(height: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              switch (_tab) {
                0 => _table(s),
                1 => _managers(s),
                2 => _value(s),
                3 => _scorers(s),
                4 => _assists(s),
                5 => _forwards(s),
                6 => _ratings(s),
                7 => _streaks(s),
                8 => _goals(s),
                _ => _numbers(s),
              },
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabChip(String label, bool on, VoidCallback onTap) => Material(
        color: on ? C.accent : const Color(0xFF1D1130),
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: on ? C.accent : C.cardBorder),
            ),
            child: Center(
              child: Text(label,
                  maxLines: 1,
                  softWrap: false,
                  style: ts(
                      size: 15,
                      weight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? C.cream : C.muted)),
            ),
          ),
        ),
      );

  // ------------------------------------------------------------- columns

  static const double _wRank = 22;
  static const double _wBadge = 20;
  static const double _wNum = 32;
  static const double _wPts = 38;
  static const double _wGd = 56;
  static const double _wMoney = 112;
  static const double _wAvg = 44;

  TextStyle _h() => ts(size: 15, weight: FontWeight.w600, color: C.faint);

  Widget _cell(String text, double w,
          {bool head = false, bool bold = false, Color? color, double size = 14}) =>
      SizedBox(
        width: w,
        child: Text(text,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            style: head
                ? _h()
                : numStyle(
                    size: size,
                    weight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: color ?? (bold ? C.cream : C.muted))),
      );

  Widget _headRow(List<Widget> cells) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
        child: Row(children: cells),
      );

  Widget _row(List<Widget> cells, {bool mine = false, VoidCallback? onTap}) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: mine ? C.accentDeep.withValues(alpha: 0.6) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: cells),
    );
    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: content,
    );
  }

  Widget _clubCell(AppState s, Club? c, {bool mine = false, bool manager = false}) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(c?.name(s.arabic) ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    ts(size: 15, weight: mine ? FontWeight.w700 : FontWeight.w600)),
            if (manager)
              Text(
                  c?.id == s.club?.id
                      ? s.managerTitle(s.arabic)
                      : S.t('مدير آلي', 'CPU manager'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w400, color: C.faint)),
          ],
        ),
      );

  Widget _badgeClub(AppState s, int clubId, {bool withManager = false}) {
    final c = s.clubById(clubId);
    return Row(
      children: [
        ClubBadge(club: c, size: 18),
        const SizedBox(width: 5),
        _clubCell(s, c,
            mine: clubId == s.club?.id, manager: withManager),
      ],
    );
  }

  Widget _playerCell(Player? p, {bool mine = false}) => Expanded(
        child: Text(p == null ? '' : (AppState.I.arabic ? p.ar : p.en),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                ts(size: 15, weight: mine ? FontWeight.w700 : FontWeight.w600)),
      );

  Widget _rankBadge(int rank) {
    final medal = switch (rank) {
      1 => const Color(0xFFD9B45B),
      2 => const Color(0xFFB1ABA4),
      3 => const Color(0xFFF2C230),
      _ => null,
    };
    return Container(
      width: _wRank,
      height: _wRank,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: medal == null ? C.surface2 : medal.withValues(alpha: 0.22),
        shape: BoxShape.circle,
        border: Border.all(color: medal ?? C.line),
      ),
      child: Text('$rank',
          style: numStyle(
              size: 15, weight: FontWeight.w700, color: medal ?? C.muted)),
    );
  }

  Widget _empty() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(notYet(),
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
      );

  String _avg(int part, int apps) =>
      apps <= 0 ? '—' : (part / apps).toStringAsFixed(2);

  // --------------------------------------------------------------- table

  Widget _table(AppState s) {
    final rows = s.leagueClubs;
    if (rows.isEmpty) return _empty();
    final me = s.club == null
        ? -1
        : rows.indexWhere((r) => r.clubId == s.club!.id);
    final want = widget.compact ? widget.rows : rows.length;
    var from = 0;
    if (widget.compact) {
      from = (me - 1 - want ~/ 2).clamp(0, (rows.length - want).clamp(0, rows.length));
    }
    final shown = rows.sublist(from, (from + want).clamp(0, rows.length));
    return Column(
      children: [
        _headRow([
          const SizedBox(width: _wRank + 6),
          const SizedBox(width: _wBadge + 6),
          Expanded(child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('لعب', 'P'), _wNum, head: true),
          _cell(S.t('ف', 'W'), _wNum, head: true),
          _cell(S.t('ت', 'D'), _wNum, head: true),
          _cell(S.t('خ', 'L'), _wNum, head: true),
          _cell(S.t('نقاط', 'Pts'), _wPts, head: true),
          _cell(S.t('له-عليه', 'GF-GA'), _wGd, head: true),
        ]),
        for (var i = 0; i < shown.length; i++)
          _row([
            _rankBadge(from + i + 1),
            const SizedBox(width: 6),
            ClubBadge(club: s.clubById(shown[i].clubId), size: _wBadge),
            const SizedBox(width: 6),
            _clubCell(s, s.clubById(shown[i].clubId),
                mine: shown[i].clubId == s.club?.id, manager: true),
            _cell('${shown[i].played}', _wNum),
            _cell('${shown[i].won}', _wNum),
            _cell('${shown[i].drawn}', _wNum),
            _cell('${shown[i].lost}', _wNum),
            _cell('${shown[i].points}', _wPts, bold: true),
            _cell('${shown[i].goalsFor}-${shown[i].goalsAgainst}', _wGd),
          ],
              mine: shown[i].clubId == s.club?.id,
              onTap: () => _openClub(shown[i].clubId)),
        if (widget.compact)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const LeagueTabsScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(S.t('الجدول كامل', 'The full table'),
                    style:
                        ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
              ),
            ),
          ),
      ],
    );
  }

  // ------------------------------------------------------------ managers

  Widget _managers(AppState s) {
    final rows = s.leagueClubs;
    if (rows.isEmpty) return _empty();
    final names = {
      for (final m in s.managerRows) m.clubId: (m.managerAr, m.managerEn),
    };
    return Column(
      children: [
        _headRow([
          Expanded(child: Text(S.t('المدرب', 'Manager'), style: _h())),
          Expanded(flex: 2, child: Text(S.t('نادي', 'Club'), style: _h())),
          Expanded(child: Text(S.t('هداف النادي', 'Top scorer'), style: _h())),
          _cell(S.t('مركز', 'Rank'), 40, head: true),
          _cell(S.t('فرق', 'Diff'), 40, head: true),
        ]),
        for (var i = 0; i < rows.length; i++)
          _row([
            Expanded(
              child: Text(
                  _managerName(s, names, rows[i].clubId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                      size: 15,
                      weight: rows[i].clubId == s.club?.id
                          ? FontWeight.w700
                          : FontWeight.w600)),
            ),
            Expanded(flex: 2, child: _badgeClub(s, rows[i].clubId)),
            Expanded(
              child: Text(
                  s.playerById(rows[i].topScorerId ?? '') == null
                      ? '—'
                      : (s.arabic
                          ? s.playerById(rows[i].topScorerId!)!.ar
                          : s.playerById(rows[i].topScorerId!)!.en),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w500, color: C.muted)),
            ),
            _cell('${i + 1}', 40),
            _cell('${rows[i].goalDifference}', 40),
          ],
              mine: rows[i].clubId == s.club?.id,
              onTap: () => _openClub(rows[i].clubId)),
      ],
    );
  }

  String _managerName(
      AppState s, Map<int, (String, String)> names, int clubId) {
    final row = names[clubId];
    if (row == null) return S.t('مدير آلي', 'CPU manager');
    final name = s.arabic ? row.$1 : row.$2;
    return name.trim().isEmpty ? S.t('مدير آلي', 'CPU manager') : name;
  }

  // --------------------------------------------------------------- value

  Widget _value(AppState s) {
    final rows = [...s.leagueClubs]
      ..sort((a, b) => b.squadValue.compareTo(a.squadValue));
    return Column(
      children: [
        _headRow([
          Expanded(child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('القيمة', 'Value'), _wMoney, head: true),
          _cell(S.t('اللاعبون', 'Squad'), 44, head: true),
          _cell(S.t('المعدل', 'Average'), 96, head: true),
        ]),
        for (final r in rows)
          _row([
            Expanded(child: _badgeClub(s, r.clubId)),
            _cell(egpShort(r.squadValue), _wMoney,
                bold: true, size: 15,
                color: r.clubId == s.club?.id ? C.accentSoft : C.cream),
            _cell('${r.squadSize}', 44),
            _cell(egpShort(r.averagePlayerValue), 96, size: 15),
          ], mine: r.clubId == s.club?.id, onTap: () => _openClub(r.clubId)),
      ],
    );
  }

  // ------------------------------------------------------------ players

  Widget _scorers(AppState s) {
    final rows = s.leagueTopScorers;
    if (rows.isEmpty) return _empty();
    final shown = rows.length > (widget.compact ? 6 : 40)
        ? rows.sublist(0, widget.compact ? 6 : 40)
        : rows;
    return Column(
      children: [
        _headRow([
          Expanded(flex: 3, child: Text(S.t('اللاعب', 'Player'), style: _h())),
          Expanded(flex: 2, child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('المباريات', 'Apps'), 58, head: true),
          _cell(S.t('أهداف', 'Goals'), 48, head: true),
          _cell(S.t('المعدل', 'Rate'), _wAvg, head: true),
        ]),
        for (final r in shown)
          _row([
            PlayerAvatar(player: s.playerById(r.playerId), size: 22),
            const SizedBox(width: 5),
            _playerCell(s.playerById(r.playerId),
                mine: r.clubId == s.club?.id),
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  ClubBadge(club: s.clubById(r.clubId), size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(s.clubById(r.clubId)?.name(s.arabic) ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            ts(size: 15, weight: FontWeight.w500, color: C.muted)),
                  ),
                ],
              ),
            ),
            _cell('${s.playerById(r.playerId)?.apps ?? 0}', 58),
            _cell('${r.goals}', 48, bold: true, color: C.accentSoft),
            _cell(_avg(r.goals, s.playerById(r.playerId)?.apps ?? 0), _wAvg),
          ],
              mine: r.clubId == s.club?.id,
              onTap: () {
                final p = s.playerById(r.playerId);
                if (p != null) _openPlayer(p);
              }),
      ],
    );
  }

  Widget _assists(AppState s) {
    final rows = s.assistLeaders;
    if (rows.isEmpty) return _empty();
    final shown = rows.length > (widget.compact ? 6 : 40)
        ? rows.sublist(0, widget.compact ? 6 : 40)
        : rows;
    return Column(
      children: [
        _headRow([
          Expanded(flex: 3, child: Text(S.t('اللاعب', 'Player'), style: _h())),
          Expanded(flex: 2, child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('المباريات', 'Apps'), 58, head: true),
          _cell(S.t('صناعة', 'Assists'), 60, head: true),
          _cell(S.t('المعدل', 'Rate'), _wAvg, head: true),
        ]),
        for (final r in shown)
          Builder(builder: (context) {
            final p = s.playerById(r.playerId);
            final club = s.clubOfPlayer(r.playerId);
            final mine = club?.id == s.club?.id;
            return _row([
              PlayerAvatar(player: p, size: 22),
              const SizedBox(width: 5),
              _playerCell(p, mine: mine),
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    ClubBadge(club: club, size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(club?.name(s.arabic) ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(size: 15,
                              weight: FontWeight.w500, color: C.muted)),
                    ),
                  ],
                ),
              ),
              _cell('${p?.apps ?? 0}', 58),
              _cell('${r.assists}', 60, bold: true, color: C.accentSoft),
              _cell(_avg(r.assists, p?.apps ?? 0), _wAvg),
            ], mine: mine, onTap: p == null ? null : () => _openPlayer(p));
          }),
      ],
    );
  }

  Widget _forwards(AppState s) {
    final rows = s.bestForwards;
    if (rows.isEmpty) return _empty();
    final shown = rows.length > (widget.compact ? 6 : 40)
        ? rows.sublist(0, widget.compact ? 6 : 40)
        : rows;
    return Column(
      children: [
        _headRow([
          Expanded(flex: 3, child: Text(S.t('اللاعب', 'Player'), style: _h())),
          Expanded(flex: 2, child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('المباريات', 'Apps'), 58, head: true),
          _cell(S.t('أهداف', 'G'), 32, head: true),
          _cell(S.t('صناعة', 'A'), 44, head: true),
          _cell(S.t('الإجمالي', 'Total'), 50, head: true),
        ]),
        for (final r in shown)
          Builder(builder: (context) {
            final p = s.playerById(r.playerId);
            final mine = r.clubId == s.club?.id;
            return _row([
              PlayerAvatar(player: p, size: 22),
              const SizedBox(width: 5),
              _playerCell(p, mine: mine),
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    ClubBadge(club: s.clubById(r.clubId), size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(s.clubById(r.clubId)?.name(s.arabic) ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(size: 15,
                              weight: FontWeight.w500, color: C.muted)),
                    ),
                  ],
                ),
              ),
              _cell('${p?.apps ?? 0}', 58),
              _cell('${r.goals}', 32),
              _cell(r.assistsKnown ? '${r.assists}' : '—', 44),
              _cell(r.assistsKnown ? '${r.total}' : '—', 50,
                  bold: true, color: C.accentSoft),
            ], mine: mine, onTap: p == null ? null : () => _openPlayer(p));
          }),
      ],
    );
  }

  Widget _ratings(AppState s) {
    final rows = <(Player, Club)>[];
    for (final c in s.clubs) {
      for (final p in c.players) {
        rows.add((p, c));
      }
    }
    rows.sort((a, b) => (b.$1.rating ?? 0).compareTo(a.$1.rating ?? 0));
    final shown = rows.length > (widget.compact ? 6 : 40)
        ? rows.sublist(0, widget.compact ? 6 : 40)
        : rows;
    return Column(
      children: [
        _headRow([
          Expanded(flex: 3, child: Text(S.t('اللاعب', 'Player'), style: _h())),
          Expanded(flex: 2, child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('المباريات', 'Apps'), 58, head: true),
          _cell(S.t('التقييم', 'Rating'), 54, head: true),
        ]),
        for (final e in shown)
          _row([
            PlayerAvatar(player: e.$1, size: 22),
            const SizedBox(width: 5),
            _playerCell(e.$1, mine: e.$2.id == s.club?.id),
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  ClubBadge(club: e.$2, size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(e.$2.name(s.arabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15,
                            weight: FontWeight.w500, color: C.muted)),
                  ),
                ],
              ),
            ),
            _cell('${e.$1.apps ?? 0}', 58),
            _cell('${e.$1.rating ?? 0}', 54, bold: true, color: C.accentSoft),
          ], mine: e.$2.id == s.club?.id, onTap: () => _openPlayer(e.$1)),
      ],
    );
  }

  // ------------------------------------------------------------- streaks

  Widget _streaks(AppState s) {
    final rows = s.leagueClubs;
    if (rows.isEmpty) return _empty();
    return Column(
      children: [
        _headRow([
          Expanded(child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('انتصارات', 'Wins'), 62, head: true),
          _cell(S.t('بدون خسارة', 'Unbeaten'), 70, head: true),
          _cell(S.t('خسارات', 'Losses'), 58, head: true),
        ]),
        for (final r in rows)
          _row([
            Expanded(child: _badgeClub(s, r.clubId)),
            _cell('${r.consecutiveWins}', 62, bold: true),
            _cell('${r.unbeaten}', 70),
            _cell('${r.consecutiveLosses}', 58),
          ], mine: r.clubId == s.club?.id, onTap: () => _openClub(r.clubId)),
      ],
    );
  }

  // --------------------------------------------------------------- goals

  Widget _goals(AppState s) {
    final rows = [...s.leagueClubs]
      ..sort((a, b) => b.goalsFor.compareTo(a.goalsFor));
    return Column(
      children: [
        _headRow([
          Expanded(child: Text(S.t('نادي', 'Club'), style: _h())),
          _cell(S.t('له', 'GF'), 38, head: true),
          _cell(S.t('عليه', 'GA'), 44, head: true),
          _cell(S.t('صفراء', 'Y'), 46, head: true),
          _cell(S.t('حمراء', 'R'), 46, head: true),
        ]),
        for (final r in rows)
          _row([
            Expanded(child: _badgeClub(s, r.clubId)),
            _cell('${r.goalsFor}', 38, bold: true),
            _cell('${r.goalsAgainst}', 44),
            _cell('${r.yellow}', 46),
            _cell('${r.red}', 46),
          ], mine: r.clubId == s.club?.id, onTap: () => _openClub(r.clubId)),
      ],
    );
  }

  // ------------------------------------------------------------- numbers

  Widget _numbers(AppState s) {
    final n = s.leagueTotals;
    Widget tile(String label, String value, IconData icon) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF241338),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: C.cardBorder),
            ),
            child: Row(
              children: [
                Icon(icon, size: 14, color: C.accentSoft),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          ts(size: 15, weight: FontWeight.w600, color: C.muted)),
                ),
                Text(value,
                    style:
                        numStyle(size: 15, weight: FontWeight.w800, color: C.cream)),
              ],
            ),
          ),
        );

    Widget pair(Widget a, Widget b) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [a, const SizedBox(width: 6), b]),
        );

    return Column(
      children: [
        pair(
          tile(S.t('الأموال المتاحة', 'Money available'),
              egpShort(s.availableMoney), Icons.account_balance_wallet_outlined),
          tile(S.t('الفلوس المنفقة', 'Money spent'), egpShort(n.moneySpent),
              Icons.paid_outlined),
        ),
        pair(
          tile(S.t('الانتقالات', 'Transfers'), '${n.transfers}',
              Icons.swap_horiz),
          tile(
              S.t('حد الانتقالات', 'Transfer limit'),
              '${s.myAsks.length} من ${AppState.maxAsks}',
              Icons.list_alt_outlined),
        ),
        pair(
          tile(S.t('معدل الانتقال', 'Average fee'),
              egpShort(n.averageTransferFee), Icons.trending_up),
          tile(S.t('المباريات', 'Matches'), '${n.matches}',
              Icons.sports_soccer),
        ),
        pair(
          tile(S.t('الأهداف', 'Goals'), '${n.goals}', Icons.sports_score),
          tile(S.t('معدل الأهداف', 'Goals/match'),
              n.goalsPerMatch.toStringAsFixed(2), Icons.percent),
        ),
        pair(
          tile(S.t('صفراء', 'Yellow'), '${n.yellow}', Icons.style_outlined),
          tile(S.t('حمراء', 'Red'), '${n.red}', Icons.dangerous_outlined),
        ),
        pair(
          tile(S.t('التعادلات', 'Draws'), '${n.draws}', Icons.drag_handle),
          tile(S.t('انتصارات المضيف', 'Home wins'), '${n.homeWins}',
              Icons.home_outlined),
        ),
        pair(
          tile(S.t('انتصارات الزائر', 'Away wins'), '${n.awayWins}',
              Icons.flight_takeoff),
          tile(S.t('أندية', 'Clubs'), '${s.clubs.length}', Icons.groups_outlined),
        ),
      ],
    );
  }
}

/// The league block as its own screen, for the menu entry.
class LeagueTabsScreen extends StatelessWidget {
  const LeagueTabsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      current: 'league',
      title: S.t('الإحصائيات', 'Statistics'),
      subtitle: S.t('${AppState.I.clubs.length} نادي · 2026/2027',
          '${AppState.I.clubs.length} clubs · 2026/2027'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        children: const [LeagueTabs()],
      ),
    );
  }
}
