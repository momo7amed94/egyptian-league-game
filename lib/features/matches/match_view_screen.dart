import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../engine/engine.dart';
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
          child: Column(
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
                              Text('$hg - $ag',
                                  style: ts(size: 40, weight: FontWeight.w900)),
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
                            GestureDetector(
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
                        itemCount: visible.length,
                        itemBuilder: (context, i) {
                          final e = visible[visible.length - 1 - i];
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
