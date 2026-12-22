import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// The league block: six tabs across the top, tapped not swiped — the table,
/// the managers, squad value, scorers, assists and the biggest contributors.
class LeagueTabs extends StatefulWidget {
  final bool compact;
  /// How many table rows the compact card shows.
  final int rows;
  const LeagueTabs({super.key, this.compact = false, this.rows = 3});

  @override
  State<LeagueTabs> createState() => _LeagueTabsState();
}

class _LeagueTabsState extends State<LeagueTabs> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final tabs = [
      S.t('الترتيب', 'Table'),
      S.t('المديرين', 'Managers'),
      S.t('القيمة', 'Value'),
      S.t('الهدافين', 'Scorers'),
      S.t('التمريرات', 'Assists'),
      S.t('المساهمين', 'Contributors'),
      S.t('التقييمات', 'Ratings'),
      S.t('الإحصائيات', 'Stats'),
    ];
    return CardBox(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Column(
        children: [
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF1D1130),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: C.line),
            ),
            child: PopupMenuButton<int>(
              initialValue: _tab,
              tooltip: '',
              offset: const Offset(0, 42),
              color: const Color(0xFF241338),
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: C.line),
              ),
              onSelected: (i) => setState(() => _tab = i),
              itemBuilder: (context) => [
                for (var i = 0; i < tabs.length; i++)
                  PopupMenuItem<int>(
                    value: i,
                    height: 38,
                    child: Row(
                      children: [
                        Icon(
                            i == _tab
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            size: 14,
                            color: i == _tab ? C.gold : C.muted),
                        const SizedBox(width: 8),
                        Text(tabs[i],
                            style: ts(
                                size: 13,
                                weight:
                                    i == _tab ? FontWeight.w800 : FontWeight.w600,
                                color: i == _tab ? C.cream : C.muted)),
                      ],
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Text(S.t('القسم', 'Section'),
                        style: ts(
                            size: 11,
                            weight: FontWeight.w600,
                            color: C.muted)),
                    const SizedBox(width: 10),
                    Text(tabs[_tab],
                        style: ts(
                            size: 14,
                            weight: FontWeight.w800,
                            color: C.cream)),
                    const SizedBox(width: 6),
                    const Icon(Icons.keyboard_arrow_down,
                        size: 20, color: C.accentSoft),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: SingleChildScrollView(
              child: switch (_tab) {
                0 => _table(s),
                1 => _managers(s),
                2 => _value(s),
                3 => _leaders(s, goals: true),
                4 => _leaders(s, goals: false),
                5 => _contributors(s),
                6 => _ratings(s),
                _ => _stats(s),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) => Material(
        color: on ? C.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: on ? C.accent : Colors.transparent),
            ),
            child: Text(label,
                maxLines: 1,
                style: ts(
                    size: 15,
                    weight: on ? FontWeight.w700 : FontWeight.w400,
                    color: on ? C.accentSoft : C.muted)),
          ),
        ),
      );

  // ------------------------------------------------------------- table

  static const double _wRank = 22;
  static const double _wBadge = 20;
  static const double _wNum = 36;
  static const double _wPts = 40;
  static const double _wGd = 62;

  Widget _table(AppState s) {
    final t = s.table;
    if (t.isEmpty) return _empty();
    final me = s.club == null ? 0 : s.rankOf(s.club!.id);
    final want = widget.compact ? widget.rows : 21;
    var from = 0;
    if (widget.compact) {
      from = (me - 1 - want ~/ 2).clamp(0, (t.length - want).clamp(0, t.length));
    }
    final shown = t.sublist(from, (from + want).clamp(0, t.length));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
          child: Row(
            children: [
              const SizedBox(width: _wRank + 6),
              const SizedBox(width: _wBadge + 6),
              Expanded(child: Text(S.t('الفريق', 'Club'), style: _h())),
              _cell(S.t('لعب', 'P'), _wNum, head: true),
              _cell(S.t('فاز', 'W'), _wNum, head: true),
              _cell(S.t('تعادل', 'D'), _wNum, head: true),
              _cell(S.t('خسر', 'L'), _wNum, head: true),
              _cell(S.t('النقاط', 'Pts'), _wPts, head: true),
              _cell(S.t('له-عليه', 'GF-GA'), _wGd, head: true),
            ],
          ),
        ),
        for (var i = 0; i < shown.length; i++)
          _tableRow(s,
              rank: from + i + 1,
              row: shown[i],
              mine: shown[i].clubId == s.club?.id),
        if (widget.compact)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const LeagueTabsScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(S.t('الجدول كامل', 'The full table'),
                    style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
              ),
            ),
          ),
      ],
    );
  }

  TextStyle _h() => ts(size: 15, weight: FontWeight.w400, color: C.faint);

  Widget _cell(String text, double w, {bool head = false, bool bold = false}) =>
      SizedBox(
        width: w,
        child: Text(text,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            style: head
                ? _h()
                : numStyle(
                    size: 15,
                    weight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: bold ? C.cream : C.muted)),
      );

  Widget _tableRow(AppState s,
      {required int rank, required LeagueRow row, required bool mine}) {
    final c = s.clubById(row.clubId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: mine ? C.accentDeep.withValues(alpha: 0.6) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          _rankBadge(rank),
          const SizedBox(width: 6),
          ClubBadge(club: c, size: _wBadge),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c?.name(s.arabic) ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 15, weight: mine ? FontWeight.w700 : FontWeight.w600)),
                Text(
                    c?.id == s.club?.id
                        ? S.t('أنت', 'You')
                        : S.t('مدير آلي', 'CPU manager'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 15, weight: FontWeight.w400, color: C.faint)),
              ],
            ),
          ),
          _cell('${row.played}', _wNum),
          _cell('${row.won}', _wNum),
          _cell('${row.drawn}', _wNum),
          _cell('${row.lost}', _wNum),
          _cell('${row.points}', _wPts, bold: true),
          _cell('${row.gf}-${row.ga}', _wGd),
        ],
      ),
    );
  }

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

  // ---------------------------------------------------------- managers

  Widget _managers(AppState s) {
    final rows = [...s.table];
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          TapRow(
            leading: _rankBadge(i + 1),
            title: s.clubById(rows[i].clubId)?.name(s.arabic) ?? '',
            note: rows[i].clubId == s.club?.id
                ? S.t('أنت', 'You')
                : S.t('مدير آلي', 'CPU manager'),
            trailing: Text('${rows[i].points}',
                style: numStyle(size: 15, weight: FontWeight.w700)),
          ),
      ],
    );
  }

  // ------------------------------------------------------------- value

  Widget _value(AppState s) {
    final rows = [...s.clubs]
      ..sort((a, b) => _clubValue(s, b).compareTo(_clubValue(s, a)));
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++)
          TapRow(
            leading: ClubBadge(club: rows[i], size: 22),
            title: rows[i].name(s.arabic),
            note: S.t('${rows[i].players.length} لاعب', '${rows[i].players.length} players'),
            trailing: Text(egpShort(_clubValue(s, rows[i])),
                style: numStyle(
                    size: 15,
                    weight: FontWeight.w700,
                    color: rows[i].id == s.club?.id ? C.accentSoft : C.cream)),
          ),
      ],
    );
  }

  int _clubValue(AppState s, Club c) =>
      c.players.fold<int>(0, (n, p) => n + s.marketValue(p));

  // ------------------------------------------------------- scorers etc.

  List<(Player, Club)> _allPlayers(AppState s) {
    final out = <(Player, Club)>[];
    for (final c in s.clubs) {
      for (final p in c.players) {
        out.add((p, c));
      }
    }
    return out;
  }

  Widget _leaders(AppState s, {required bool goals}) {
    final rows = _allPlayers(s)
        .where((e) => ((goals ? e.$1.goals : e.$1.assists) ?? 0) > 0)
        .toList()
      ..sort((a, b) => ((goals ? b.$1.goals : b.$1.assists) ?? 0)
          .compareTo((goals ? a.$1.goals : a.$1.assists) ?? 0));
    if (rows.isEmpty) return _empty();
    return Column(
      children: [
        for (var i = 0; i < rows.length && i < (widget.compact ? 6 : 20); i++)
          TapRow(
            leading: PlayerAvatar(player: rows[i].$1, size: 24),
            title: rows[i].$1.ar,
            note: rows[i].$2.name(s.arabic),
            trailing: Text('${(goals ? rows[i].$1.goals : rows[i].$1.assists) ?? 0}',
                style: numStyle(size: 16, weight: FontWeight.w700, color: C.accentSoft)),
          ),
      ],
    );
  }

  Widget _contributors(AppState s) {
    final rows = _allPlayers(s)
        .where((e) => ((e.$1.goals ?? 0) + (e.$1.assists ?? 0)) > 0)
        .toList()
      ..sort((a, b) => ((b.$1.goals ?? 0) + (b.$1.assists ?? 0))
          .compareTo((a.$1.goals ?? 0) + (a.$1.assists ?? 0)));
    if (rows.isEmpty) return _empty();
    return Column(
      children: [
        for (var i = 0; i < rows.length && i < (widget.compact ? 6 : 20); i++)
          TapRow(
            leading: PlayerAvatar(player: rows[i].$1, size: 24),
            title: rows[i].$1.ar,
            note: S.t('${rows[i].$1.goals ?? 0} هدف · ${rows[i].$1.assists ?? 0} صناعة',
                '${rows[i].$1.goals ?? 0} goals · ${rows[i].$1.assists ?? 0} assists'),
            trailing: Text('${(rows[i].$1.goals ?? 0) + (rows[i].$1.assists ?? 0)}',
                style: numStyle(size: 16, weight: FontWeight.w700, color: C.accentSoft)),
          ),
      ],
    );
  }

  Widget _ratings(AppState s) {
    final rows = _allPlayers(s)
      ..sort((a, b) => (b.$1.rating ?? 0).compareTo(a.$1.rating ?? 0));
    return Column(
      children: [
        for (var i = 0; i < rows.length && i < (widget.compact ? 6 : 20); i++)
          TapRow(
            leading: PlayerAvatar(player: rows[i].$1, size: 24),
            title: rows[i].$1.ar,
            note: rows[i].$2.name(s.arabic),
            trailing: Text('${rows[i].$1.rating ?? 0}',
                style: numStyle(size: 16, weight: FontWeight.w700, color: C.accentSoft)),
          ),
      ],
    );
  }

  Widget _stats(AppState s) {
    final t = s.table;
    final played = t.fold<int>(0, (n, r) => n + r.played) ~/ 2;
    final goals = t.fold<int>(0, (n, r) => n + r.gf);
    final avg = played == 0 ? 0.0 : goals / played;
    return Column(
      children: [
        StatTile(S.t('ماتشات اتلعبت', 'Matches played'), '$played'),
        const SizedBox(height: 6),
        StatTile(S.t('أهداف الدوري', 'League goals'), '$goals'),
        const SizedBox(height: 6),
        StatTile(S.t('متوسط الأهداف', 'Goals per match'), avg.toStringAsFixed(2)),
        const SizedBox(height: 6),
        StatTile(S.t('الأندية', 'Clubs'), '${s.clubs.length}'),
        const SizedBox(height: 6),
        StatTile(S.t('الجولة', 'Matchday'),
            '\u2066${s.currentRound}/${AppState.leagueRounds}\u2069'),
      ],
    );
  }

  Widget _empty() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(notYet(), style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
      );
}

/// The league block as its own screen, for the menu entry.
class LeagueTabsScreen extends StatelessWidget {
  const LeagueTabsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      current: 'league',
      title: S.t('الدوري', 'The league'),
      subtitle: S.t('${AppState.I.clubs.length} نادي · 2026/2027',
          '${AppState.I.clubs.length} clubs · 2026/2027'),
      body: const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: LeagueTabs(),
      ),
    );
  }
}
