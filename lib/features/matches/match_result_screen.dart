import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/tactics.dart';
import '../../widgets/common.dart';
import 'match_stats_screen.dart';
import 'match_view_screen.dart';

/// The match summary: the final score, the referee, the man of the match and
/// the two pundit rows that read the first and the second half back.
class MatchResultScreen extends StatelessWidget {
  final Fixture? fixture;
  const MatchResultScreen({super.key, this.fixture});

  Fixture? _pick(AppState s) {
    if (fixture != null) return fixture;
    final played = s.schedule.where((f) => s.results.containsKey(f.id)).toList();
    if (played.isEmpty) return null;
    final mine = played.where((f) =>
        s.club != null && (f.homeId == s.club!.id || f.awayId == s.club!.id));
    final pool = mine.isNotEmpty ? mine.toList() : played;
    return pool.last;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final f = _pick(s);
    final r = f == null ? null : s.resultFor(f);
    final home = f == null ? null : s.clubById(f.homeId);
    final away = f == null ? null : s.clubById(f.awayId);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(s, f),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: (f == null || r == null)
                      ? Center(
                          child: Text(
                              S.t('مفيش ماتش خلص لسه',
                                  'No match has finished yet'),
                              style: ts(
                                  size: 15,
                                  weight: FontWeight.w600,
                                  color: C.muted)),
                        )
                      : LayoutBuilder(builder: (context, box) {
                          final statsBtn = _button(
                              S.t('الإحصاءات', 'Stats'),
                              () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          MatchStatsScreen(fixture: f))),
                              true);
                          final doneBtn = _button(
                              S.t('تمام', 'Done'),
                              () => Navigator.of(context).maybePop(),
                              false);
                          final replayBtn = _button(
                              S.t('إعادة', 'Replay'),
                              () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          MatchViewScreen(fixture: f, result: r))),
                              false);
                          if (box.maxHeight < 420) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Column(
                                    children: [
                                      Expanded(
                                          child: _scoreCard(
                                              s, r, home, away, ar,
                                              compact: true)),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Expanded(child: statsBtn),
                                          const SizedBox(width: 5),
                                          Expanded(child: replayBtn),
                                          const SizedBox(width: 5),
                                          Expanded(child: doneBtn),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                    flex: 5,
                                    child: _scorers(s, r, home, away, ar,
                                        compact: true)),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: Column(
                                    children: [
                                      _refereeCard(s, r),
                                      const SizedBox(height: 6),
                                      Expanded(
                                          child: _halfRow(s, r, home, away, 1,
                                              true, ar,
                                              compact: true)),
                                      const SizedBox(height: 6),
                                      Expanded(
                                          child: _halfRow(s, r, home, away, 2,
                                              false, ar,
                                              compact: true)),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Center(
                                child: SizedBox(
                                  width: box.maxWidth * 0.70,
                                  height: 180,
                                  child: _scoreCard(s, r, home, away, ar),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(flex: 6, child: _scorers(s, r, home, away, ar)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 4,
                                      child: Column(
                                        children: [
                                          _refereeCard(s, r),
                                          const SizedBox(height: 6),
                                          Expanded(
                                              child: _halfRow(
                                                  s, r, home, away, 1, true, ar)),
                                          const SizedBox(height: 6),
                                          Expanded(
                                              child: _halfRow(s, r, home,
                                                  away, 2, false, ar)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _button(
                                      S.t('الإحصاءات', 'Stats'),
                                      () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                              builder: (_) => MatchStatsScreen(
                                                  fixture: f))),
                                      true),
                                  const SizedBox(width: 10),
                                  _button(
                                      S.t('إعادة', 'Replay'),
                                      () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                              builder: (_) => MatchViewScreen(
                                                  fixture: f, result: r))),
                                      false),
                                  const SizedBox(width: 10),
                                  _button(
                                      S.t('تمام', 'Done'),
                                      () => Navigator.of(context).maybePop(),
                                      false),
                                ],
                              ),
                            ],
                          );
                        }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- header

  Widget _header(AppState s, Fixture? f) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF241338), Color(0xFF1A1030)],
        ),
        border: Border(bottom: BorderSide(color: C.cardBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: C.green.withValues(alpha: 0.18),
              border: Border.all(color: C.green.withValues(alpha: 0.7)),
            ),
            child: const Icon(Icons.flag, size: 15, color: C.green),
          ),
          const SizedBox(width: 10),
          Text(S.t('ملخص الماتش', 'Match summary'),
              style: ts(size: 18, weight: FontWeight.w800, color: C.cream)),
          const Spacer(),
          if (f != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0x6612101A),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: C.cardBorder),
              ),
              child: Text(S.t('الجولة ${f.round}', 'Round ${f.round}'),
                  style: ts(size: 12, weight: FontWeight.w700, color: C.muted)),
            ),
        ],
      ),
    );
  }

  // --------------------------------------------------------- score card

  Widget _scoreCard(
      AppState s, MatchResult r, Club? home, Club? away, bool ar,
      {bool compact = false}) {
    final big = compact ? 34.0 : 44.0;
    final small = compact ? 26.0 : 34.0;
    final goals = r.events.where((e) => e.type == 'goal').toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1145), Color(0xFF150D24)],
        ),
        border: Border.all(color: const Color(0xFF433F44)),
      ),
      child: Column(
        mainAxisAlignment:
            compact ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _teamBlock(home, ar, compact: compact)),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${r.homeGoals}',
                          style: numStyle(
                              size: big, weight: FontWeight.w900, color: C.cream)),
                      Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: compact ? 5 : 8),
                        child: Text('-',
                            style: ts(
                                size: small,
                                weight: FontWeight.w700,
                                color: C.muted)),
                      ),
                      Text('${r.awayGoals}',
                          style: numStyle(
                              size: big, weight: FontWeight.w900, color: C.cream)),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: C.green.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: C.green.withValues(alpha: 0.6)),
                    ),
                    child: Text(S.t('انتهت', 'FT'),
                        style: ts(
                            size: 12, weight: FontWeight.w800, color: C.green)),
                  ),
                ],
              ),
              Expanded(child: _teamBlock(away, ar, compact: compact)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0x6612101A),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: C.warning.withValues(alpha: 0.35)),
            ),
            child: compact
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, size: 13, color: C.warning),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(S.t('أفضل لاعب', 'Man of the match'),
                                style: ts(
                                    size: 9,
                                    weight: FontWeight.w600,
                                    color: C.muted)),
                            Text(ar ? r.motmAr : r.motmEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ts(
                                    size: 11,
                                    weight: FontWeight.w800,
                                    color: C.cream)),
                          ],
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, size: 14, color: C.warning),
                      const SizedBox(width: 6),
                      Text(S.t('أفضل لاعب: ', 'Man of the match: '),
                          style: ts(
                              size: 12,
                              weight: FontWeight.w600,
                              color: C.muted)),
                      Flexible(
                        child: Text(ar ? r.motmAr : r.motmEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(
                                size: 12,
                                weight: FontWeight.w800,
                                color: C.cream)),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _scorers(
      AppState s, MatchResult r, Club? home, Club? away, bool ar,
      {bool compact = false}) {
    final goals = r.events.where((e) => e.type == 'goal').toList();
    if (goals.isEmpty) {
      return Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xCC1A1226),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF433F44)),
        ),
        child: Text(S.t('ماتش من غير أهداف', 'A match without goals'),
            style: ts(size: 13, weight: FontWeight.w600, color: C.muted)),
      );
    }
    final half = (goals.length / 2).ceil();
    final cols = [goals.sublist(0, half), goals.sublist(half)];
    Widget row(MatchEvent e) {
      final mine = e.clubId == home?.id;
      return Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? 2 : 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: C.green.withValues(alpha: 0.16),
                border: Border.all(color: C.green.withValues(alpha: 0.55)),
              ),
              child: Text("${e.minute}'",
                  style: numStyle(
                      size: 9, weight: FontWeight.w900, color: C.green)),
            ),
            const SizedBox(width: 6),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    mine ? const Color(0xFFF2C230) : const Color(0xFFB071E8),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(ar ? e.textAr : e.textEn,
                  maxLines: compact ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                      size: compact ? 11 : 12,
                      weight: FontWeight.w600,
                      color: C.cream)),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      decoration: BoxDecoration(
        color: const Color(0xCC1A1226),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF433F44)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('الهدافين', 'Goalscorers'),
              style: ts(size: 13, weight: FontWeight.w800, color: C.cream)),
          const SizedBox(height: 4),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cols.length; i++) ...[
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [for (final e in cols[i]) row(e)],
                    ),
                  ),
                  if (i == 0) const SizedBox(width: 10),
                ],
              ],
            ),
          ),
          const Divider(height: 12, color: Color(0x22EFE7DA)),
          if (compact)
            Column(
              children: [
                _miniStat(S.t('تسديدات', 'Shots'), '${r.homeShots}',
                    '${r.awayShots}'),
                const SizedBox(height: 3),
                _miniStat(S.t('على المرمى', 'On target'),
                    '${r.homeOnTarget}', '${r.awayOnTarget}'),
                const SizedBox(height: 3),
                _miniStat(S.t('استحواذ', 'Possession'),
                    '${r.homePossession}%', '${100 - r.homePossession}%'),
              ],
            )
          else
            Row(
              children: [
                _footStat(S.t('تسديدات', 'Shots'), '${r.homeShots}',
                    '${r.awayShots}'),
                _footStat(S.t('على المرمى', 'On target'),
                    '${r.homeOnTarget}', '${r.awayOnTarget}'),
                _footStat(S.t('استحواذ', 'Possession'),
                    '${r.homePossession}%', '${100 - r.homePossession}%'),
              ],
            ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String home, String away) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: ts(size: 10, weight: FontWeight.w600, color: C.muted)),
        _pair(home, away, 10),
      ],
    );
  }

  /// Home value first (rightmost in RTL), then the dash, then away.
  Widget _pair(String home, String away, double size) {
    final st = numStyle(size: size, weight: FontWeight.w800, color: C.cream);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(home, style: st),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Text('-', style: st),
        ),
        Text(away, style: st),
      ],
    );
  }

  Widget _footStat(String label, String home, String away) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 11, weight: FontWeight.w600, color: C.muted)),
          const SizedBox(height: 2),
          _pair(home, away, 12),
        ],
      ),
    );
  }

  Widget _button(String label, VoidCallback onTap, bool primary) {
    return SizedBox(
      height: 32,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          gradient: primary
              ? const LinearGradient(colors: [C.accentSoft, C.accent])
              : null,
          color: primary ? null : const Color(0x33EFE7DA),
          border: Border.all(
              color: primary ? C.accentSoft : const Color(0x33EFE7DA)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: Text(label,
                    maxLines: 1,
                    softWrap: false,
                    style: ts(
                        size: 13,
                        weight: FontWeight.w800,
                        color: primary ? C.cream : C.muted)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _teamBlock(Club? c, bool ar, {bool compact = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClubBadge(club: c, size: compact ? 38 : 46),
        const SizedBox(height: 5),
        Text(c?.name(ar) ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(size: 13, weight: FontWeight.w700, color: C.cream)),
      ],
    );
  }

  // ------------------------------------------------------ referee card

  Widget _refereeCard(AppState s, MatchResult r) {
    final ref = s.referee;
    final tone = Color(int.parse(ref.hex));
    final style = switch (ref.maxTackle) {
      1 => S.t('صارم', 'strict'),
      3 => S.t('متسامح', 'lenient'),
      _ => S.t('متوسط', 'balanced'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xCC1A1226),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF433F44)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CustomPaint(painter: _WhistlePainter(tone: tone)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(S.t('حكم المباراة', 'Referee'),
                    style: ts(
                        size: 11, weight: FontWeight.w600, color: C.muted)),
                Text(S.t('حكم $style', 'A $style referee'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                        size: 13, weight: FontWeight.w800, color: C.cream)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: tone.withValues(alpha: 0.7)),
            ),
            child: Text(s.arabic ? ref.ar : ref.id,
                style: ts(size: 10, weight: FontWeight.w800, color: tone)),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------- half rows

  /// The label a stored event carries, never a made-up one.
  String _evLabel(String type) {
    switch (type) {
      case 'goal':
        return S.t('هدف', 'goal');
      case 'card':
        return S.t('إنذار', 'yellow');
      case 'red':
        return S.t('طرد', 'red');
      case 'sub':
        return S.t('تبديل', 'sub');
      case 'injury':
        return S.t('إصابة', 'injury');
      case 'tactic':
        return S.t('تكتيك', 'tactic');
      case 'attack':
        return S.t('هجمة', 'attack');
      case 'tackle':
        return S.t('تدخل', 'tackle');
      default:
        return type;
    }
  }

  Color _evTone(String type) {
    switch (type) {
      case 'goal':
        return C.green;
      case 'card':
        return C.warning;
      case 'red':
        return C.red;
      case 'sub':
        return C.accentSoft;
      default:
        return C.muted;
    }
  }

  Widget _halfRow(AppState s, MatchResult r, Club? home, Club? away, int half,
      bool first, bool ar,
      {bool compact = false}) {
    final lo = first ? 0 : 45;
    final hi = first ? 45 : 90;
    final inHalf =
        r.events.where((e) => e.minute >= lo && e.minute <= hi).toList();
    final goals =
        inHalf.where((e) => e.type == 'goal').toList();
    final cards = inHalf.where((e) => e.type == 'card').length;

    // The summary shows goals, bookings and substitutions only, six at most.
    final picked = inHalf
        .where((e) =>
            e.type == 'goal' ||
            e.type == 'card' ||
            e.type == 'red' ||
            e.type == 'sub')
        .toList();
    final shown = picked.take(6).toList();
    final extra = picked.length - shown.length;
    final homeName = home?.name(ar) ?? '';
    final awayName = away?.name(ar) ?? '';

    String line;
    if (goals.isEmpty) {
      line = S.t(
          'شوط من غير أهداف، الفريقين اتكافحوا في الوسط وقليل فرص حقيقية.',
          'No goals in this half: a midfield scrap with few real chances.');
    } else {
      final last = goals.last;
      final scorer = last.clubId == home?.id ? homeName : awayName;
      final n = goals.length;
      final count = n == 1
          ? S.t('هدف واحد', 'one goal')
          : (n == 2 ? S.t('هدفان', 'two goals') : S.t('$n أهداف', '$n goals'));
      line = S.t(
          '$count في الشوط، وآخرهم لـ$scorer في الدقيقة ${last.minute}.',
          '$count in this half, the last for $scorer on ${last.minute} minutes.');
    }
    if (cards > 0) {
      final cn = cards == 1
          ? S.t('إنذار واحد', 'one booking')
          : (cards == 2 ? S.t('إنذارين', 'two bookings') : S.t('$cards إنذارات', '$cards bookings'));
      line = S.t('$line و$cn.', '$line and $cn.');
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
      decoration: BoxDecoration(
        color: const Color(0xCC1A1226),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF433F44)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact) ...[
            SizedBox(
              width: 34,
              height: 34,
              child: CustomPaint(painter: _PunditPainter(first: first)),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(
                        color: C.accent.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(6),
                        border:
                            Border.all(color: C.accent.withValues(alpha: 0.6)),
                      ),
                      child: Text(
                          first
                              ? S.t('الشوط الأول', 'First half')
                              : S.t('الشوط الثاني', 'Second half'),
                          style: ts(
                              size: 10,
                              weight: FontWeight.w800,
                              color: C.accentSoft)),
                    ),
                    const Spacer(),
                    Text(
                        first
                            ? '${r.homeGoals >= 0 ? '' : ''}0-45'
                            : '45-90',
                        style: numStyle(
                            size: 10, weight: FontWeight.w700, color: C.muted)),
                  ],
                ),
                if (!compact) ...[
                  const SizedBox(height: 3),
                  Text(line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                          size: 12, weight: FontWeight.w600, color: C.cream)),
                  const SizedBox(height: 5),
                ] else
                  const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final e in shown)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _evTone(e.type).withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: _evTone(e.type)
                                  .withValues(alpha: 0.55)),
                            ),
                            child: Text("${e.minute}' ${_evLabel(e.type)}",
                                style: ts(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: _evTone(e.type))),
                          ),
                        if (extra > 0)
                          Text(S.t('+$extra أحداث', '+$extra more'),
                              style: ts(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: C.muted)),
                      ],
                    ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A whistle for the referee card.
class _WhistlePainter extends CustomPainter {
  final Color tone;
  const _WhistlePainter({required this.tone});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(
      Offset(w / 2, h / 2),
      w / 2,
      Paint()..color = const Color(0xFF2A2036),
    );
    final body = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.22, h * 0.40, w * 0.46, h * 0.26),
          Radius.circular(h * 0.10)))
      ..addOval(Rect.fromCircle(
          center: Offset(w * 0.34, h * 0.52), radius: w * 0.14));
    canvas.drawPath(body, Paint()..color = const Color(0xFFEFE7DA));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, h * 0.46, w * 0.16, h * 0.09),
      Paint()..color = tone,
    );
    canvas.drawCircle(
      Offset(w * 0.34, h * 0.52),
      w * 0.05,
      Paint()..color = const Color(0xFF2A2036),
    );
  }

  @override
  bool shouldRepaint(covariant _WhistlePainter old) => old.tone != tone;
}

/// A pundit bust for the half-time read.
class _PunditPainter extends CustomPainter {
  final bool first;
  const _PunditPainter({required this.first});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(
        Offset(w / 2, h / 2), w / 2, Paint()..color = const Color(0xFF2A2036));
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.40),
      w * 0.17,
      Paint()..color = const Color(0xFFD3A57F),
    );
    final body = Path()
      ..moveTo(w * 0.18, h)
      ..quadraticBezierTo(w * 0.5, h * 0.50, w * 0.82, h)
      ..close();
    canvas.drawPath(
        body,
        Paint()
          ..color =
              first ? const Color(0xFFEFE7DA) : const Color(0xFF4A3168));
    // headset mic
    canvas.drawLine(
      Offset(w * 0.36, h * 0.44),
      Offset(w * 0.42, h * 0.62),
      Paint()
        ..color = const Color(0xFFEFE7DA)
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _PunditPainter old) => old.first != first;
}
