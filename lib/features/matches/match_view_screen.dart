import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import 'package:egypt_engine/engine.dart';
import '../../widgets/common.dart';

class MatchViewScreen extends StatefulWidget {
  final Fixture fixture;
  final MatchResult result;
  const MatchViewScreen({super.key, required this.fixture, required this.result});

  @override
  State<MatchViewScreen> createState() => _MatchViewScreenState();
}

class _MatchViewScreenState extends State<MatchViewScreen> {
  int _minute = 0;
  Timer? _t;
  bool _done = false;
  double _speed = 1; // x1, x2, x4

  // ninety minutes of football in about five real minutes at x1
  static const int _msPerMinute = 3200;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _t?.cancel();
    _t = Timer.periodic(
        Duration(milliseconds: (_msPerMinute / _speed).round()), (t) {
      if (!mounted) return;
      setState(() {
        _minute += 1;
        if (_minute >= 90) {
          _minute = 90;
          _done = true;
          t.cancel();
          AppState.I.markMatchWatched();
        }
      });
    });
  }

  void _skip() {
    _t?.cancel();
    setState(() {
      _minute = 90;
      _done = true;
    });
    AppState.I.markMatchWatched();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final home = s.clubById(widget.fixture.homeId);
    final away = s.clubById(widget.fixture.awayId);
    final r = widget.result;

    var hg = 0;
    var ag = 0;
    final visible = <MatchEvent>[];
    for (final e in r.events) {
      if (e.minute > _minute) continue;
      visible.add(e);
      if (e.type == 'goal') {
        if (e.clubId == widget.fixture.homeId) {
          hg++;
        } else {
          ag++;
        }
      }
    }

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ScrollAway(
            header: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScreenHeader(
        trailing: const LangToggle(),
                title: S.t('الماتش', 'Match'),
                subtitle: S.t('الجولة ${widget.fixture.round} · 2026/2027',
                    'Round ${widget.fixture.round} · 2026/2027'),
              ),
                Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CardBox(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: _team(home, ar)),
                          Column(
                            children: [
                              // Two numbers, not one string: in an Arabic
                              // layout a "1 - 0" string flips and reads as a
                              // defeat. Laid out as a row, the home score
                              // always sits beside the home badge.
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('$hg',
                                      style: ts(
                                          size: 40, weight: FontWeight.w900)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: Text('-',
                                        style: ts(
                                            size: 34,
                                            weight: FontWeight.w700,
                                            color: C.muted)),
                                  ),
                                  Text('$ag',
                                      style: ts(
                                          size: 40, weight: FontWeight.w900)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(_done ? S.t('انتهت', 'FT') : S.t('الدقيقة $_minute', 'Minute $_minute'),
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w700,
                                      color: _done ? C.accent : C.green)),
                            ],
                          ),
                          Expanded(child: _team(away, ar)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _minute / 90,
                          minHeight: 6,
                          backgroundColor: C.line,
                          valueColor: const AlwaysStoppedAnimation(C.accent),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final sp in [1.0, 2.0, 4.0]) ...[
                            GestureDetector(behavior: HitTestBehavior.opaque, 
                              onTap: _done
                                  ? null
                                  : () {
                                      setState(() => _speed = sp);
                                      _start();
                                    },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: _speed == sp ? C.selected : C.surface2,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: _speed == sp ? C.accent : C.line),
                                ),
                                child: Text(
                                    S.t('×${sp.round()}', 'x${sp.round()}'),
                                    style: numStyle(
                                        size: 15,
                                        weight: FontWeight.w700,
                                        color: _speed == sp
                                            ? C.accentSoft
                                            : C.muted)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
                const SizedBox(height: 10),
              ],
            ),
            body: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: Text(
                            S.t('مفيش أحداث لسه — استنى الماتش يبدأ',
                                'No events yet — wait for kick off'),
                            style: ts(
                                size: 16,
                                weight: FontWeight.w400,
                                color: C.muted)),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                        itemCount: visible.length + (_done ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (_done && i == 0) {
                            return _report(r, ar);
                          }
                          final e = visible[visible.length - 1 - (i - (_done ? 1 : 0))];
                          return _eventRow(e, ar);
                        },
                      ),
              ),
                Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Row(
                  children: [
                    if (!_done)
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            onPressed: _skip,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: C.line),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: Text(S.t('تخطي للنهاية', 'Skip to full time'),
                                style: ts(size: 16, weight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    if (!_done) const SizedBox(width: 10),
                    Expanded(
                      child: GoldButton(
                        label: _done
                            ? S.t('رجوع', 'Back')
                            : S.t('متابعة', 'Keep watching'),
                        onTap: () {
                          if (_done) {
                            Navigator.of(context).pop();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The report after the whistle: the numbers the match produced, what the
  /// analyst made of them, and a rating for every man who started.
  Widget _report(MatchResult r, bool ar) {
    final s = AppState.I;
    final home = r.homeId == s.club?.id;
    final mine = home ? r.homeId : r.awayId;
    final myPoss = home ? r.homePossession : 100 - r.homePossession;
    final myShots = home ? r.homeShots : r.awayShots;
    final oppShots = home ? r.awayShots : r.homeShots;
    final myOn = home ? r.homeOnTarget : r.awayOnTarget;
    final oppOn = home ? r.awayOnTarget : r.homeOnTarget;
    final myCorners = home ? r.homeCorners : r.awayCorners;
    final oppCorners = home ? r.awayCorners : r.homeCorners;
    final myGoals = home ? r.homeGoals : r.awayGoals;
    final oppGoals = home ? r.awayGoals : r.homeGoals;
    final myZones = home ? r.homeZones : r.awayZones;
    final oppZones = home ? r.awayZones : r.homeZones;

    final squad = s.clubById(mine)?.players ?? const [];
    final rows = squad.where((p) => r.ratings.containsKey(p.id)).toList()
      ..sort((a, b) => (r.ratings[b.id] ?? 0).compareTo(r.ratings[a.id] ?? 0));

    Widget stat(String label, String a, String b) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              SizedBox(
                  width: 46,
                  child: Text(a,
                      style: numStyle(
                          size: 16, weight: FontWeight.w700, color: C.cream))),
              Expanded(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
              ),
              SizedBox(
                  width: 46,
                  child: Text(b,
                      textAlign: TextAlign.end,
                      style: numStyle(
                          size: 16, weight: FontWeight.w700, color: C.cream))),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.t('تقرير الماتش', 'Match report'),
                style: ts(size: 17, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            stat(S.t('الاستحواذ', 'Possession'), '$myPoss%', '${100 - myPoss}%'),
            stat(S.t('تسديدات', 'Shots'), '$myShots', '$oppShots'),
            stat(S.t('على المرمى', 'On target'), '$myOn', '$oppOn'),
            stat(S.t('ركنيات', 'Corners'), '$myCorners', '$oppCorners'),
            const Divider(color: C.line, height: 18),
            Text(S.t('اللعب في الملعب', 'Where the play was'),
                style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
            const SizedBox(height: 6),
            stat(S.t('الثلث الدفاعي', 'Own third'), '${myZones[0]}%', '${oppZones[0]}%'),
            stat(S.t('الوسط', 'Middle'), '${myZones[1]}%', '${oppZones[1]}%'),
            stat(S.t('الثلث الهجومي', 'Final third'), '${myZones[2]}%', '${oppZones[2]}%'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: C.surface2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.line),
              ),
              child: Text(
                punditLine(
                  arabic: ar,
                  possession: myPoss,
                  goalsFor: myGoals,
                  goalsAgainst: oppGoals,
                  shots: myShots,
                  onTarget: myOn,
                ),
                style: ts(size: 15, weight: FontWeight.w400, color: C.cream),
              ),
            ),
            if (rows.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(S.t('تقييم اللاعبين', 'Player ratings'),
                  style: ts(size: 17, weight: FontWeight.w700)),
              const SizedBox(height: 6),
              for (final p in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(ar ? p.ar : p.en,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(
                                size: 15, weight: FontWeight.w500, color: C.cream)),
                      ),
                      Text('${r.ratings[p.id]}',
                          style: numStyle(
                              size: 15,
                              weight: FontWeight.w700,
                              color: ratingColor(
                                  ((r.ratings[p.id] ?? 6) * 10).round()))),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _team(Club? c, bool ar) {
    return Column(
      children: [
        ClubBadge(club: c, size: 54),
        const SizedBox(height: 8),
        Text(c?.name(ar) ?? '',
            textAlign: TextAlign.center,
            maxLines: 2,
            style: ts(size: 15, weight: FontWeight.w700, height: 1.2)),
      ],
    );
  }

  Widget _eventRow(MatchEvent e, bool ar) {
    final s = AppState.I;
    final isGoal = e.type == 'goal';
    final isFlow = e.type == 'attack' || e.type == 'tackle';
    final club = e.clubId == null ? null : s.clubById(e.clubId!);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 42,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: isGoal ? C.accent.withValues(alpha: 0.16) : C.surface2,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isGoal ? C.accent : C.line),
            ),
            child: Text(S.t('د ${e.minute}', '${e.minute}\''),
                style: ts(
                    size: 15,
                    weight: FontWeight.w700,
                    color: isGoal ? C.accentSoft : C.muted)),
          ),
          const SizedBox(width: 10),
          if (club != null) ...[
            ClubBadge(club: club, size: 22),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(ar ? e.textAr : e.textEn,
                style: ts(
                        size: 16,
                        weight: isGoal ? FontWeight.w700 : FontWeight.w400)
                    .copyWith(color: isFlow ? C.muted : null)),
          ),
        ],
      ),
    );
  }
}
