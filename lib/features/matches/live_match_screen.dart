import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../engine/engine.dart';
import '../../engine/live_match.dart';
import '../../widgets/common.dart';

/// The manager's own match, minute by minute.
///
/// Everything here belongs to the manager: the clock can be paused by opening
/// the bench, and up to five players in three windows can be changed while the
/// match is running. A substitution changes the eleven, so it changes the
/// rating and the rest of the result.
class LiveMatchScreen extends StatefulWidget {
  const LiveMatchScreen({super.key});

  @override
  State<LiveMatchScreen> createState() => _LiveMatchScreenState();
}

class _LiveMatchScreenState extends State<LiveMatchScreen> {
  LiveMatch? _live;
  Timer? _t;
  int _minute = 0;
  double _speed = 1;
  bool _done = false;

  static const int _msPerMinute = 3200;

  @override
  void initState() {
    super.initState();
    _live = AppState.I.liveMatch ?? AppState.I.startLiveMatch();
    final q = Uri.base.queryParameters;
    if (q['subdemo'] == '1') {
      // Screenshot build: two substitutions already made in one window.
      final live = _live;
      if (live != null) {
        live.advanceTo(55);
        _minute = 55;
        final me = AppState.I.club?.id == live.fixture.homeId
            ? live.home
            : live.away;
        final home = AppState.I.club?.id == live.fixture.homeId;
        final out = me.onPitch.skip(1).take(2).toList();
        for (var i = 0; i < 2 && i < me.bench.length; i++) {
          live.substitute(
              homeSide: home, outId: out[i].id, inId: me.bench[i].id);
        }
      }
    }
    _start();
    if (q['bench'] == '1') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openBench(AppState.I.club?.id == _live?.fixture.homeId);
      });
    }
  }

  void _start() {
    _t?.cancel();
    if (_live == null || _done) return;
    _t = Timer.periodic(
        Duration(milliseconds: (_msPerMinute / _speed).round()), (t) {
      if (!mounted) return;
      setState(() {
        _minute = (_minute + 1).clamp(0, 90);
        _live!.advanceTo(_minute);
        if (_minute >= 90) {
          _done = true;
          t.cancel();
          AppState.I.finishLiveMatch();
        }
      });
    });
  }

  void _pause() => _t?.cancel();

  void _skip() {
    _t?.cancel();
    final live = _live;
    if (live == null) return;
    setState(() {
      _minute = 90;
      live.advanceTo(90);
      _done = true;
    });
    AppState.I.finishLiveMatch();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _openBench(bool homeSide) async {
    final live = _live;
    if (live == null || _done) return;
    _pause();
    final side = homeSide ? live.home : live.away;
    final out = await showModalBottomSheet<PlayerPick>(
      context: context,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _PickSheet(
        title: S.t('مين يخرج من الملعب؟', 'Who comes off?'),
        players: side.onPitch,
        ar: AppState.I.arabic,
      ),
    );
    if (out == null || !mounted) {
      _start();
      return;
    }
    if (!mounted) return;
    final coming = await showModalBottomSheet<PlayerPick>(
      context: context,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => _PickSheet(
        title: S.t('مين ينزل مكانه؟', 'Who comes on?'),
        players: side.bench,
        ar: AppState.I.arabic,
      ),
    );
    if (coming == null || !mounted) {
      _start();
      return;
    }
    final ok = live.substitute(
        homeSide: homeSide, outId: out.id, inId: coming.id);
    setState(() {});
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(S.t('مش مسموح بتبديل تاني — النوافذ خلصت.',
            'No substitution allowed — the windows are used up.')),
      ));
    }
    _start();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final live = _live;
    if (live == null) {
      return Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: Center(
              child: Text(S.t('مفيش ماتش دلوقتي', 'No match right now'),
                  style: ts(size: 17, weight: FontWeight.w600)),
            ),
          ),
        ),
      );
    }
    final home = s.clubById(live.fixture.homeId);
    final away = s.clubById(live.fixture.awayId);
    final myId = s.club?.id;
    final iAmHome = myId == live.fixture.homeId;
    final me = iAmHome ? live.home : live.away;
    final shown = live.events.where((e) => e.minute <= _minute).toList();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                trailing: const LangToggle(),
                title: S.t('الماتش', 'Match'),
                subtitle: S.t('الجولة ${live.fixture.round} · 2026/2027',
                    'Round ${live.fixture.round} · 2026/2027'),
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
                              Text('${live.homeGoals} - ${live.awayGoals}',
                                  style: ts(size: 40, weight: FontWeight.w900)),
                              const SizedBox(height: 2),
                              Text(
                                  _done
                                      ? S.t('انتهت', 'FT')
                                      : S.t('الدقيقة $_minute',
                                          'Minute $_minute'),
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
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: C.surface2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: C.line),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.swap_horiz,
                                size: 20,
                                color: me.subsLeft > 0 && me.windowsLeft > 0
                                    ? C.accentSoft
                                    : C.muted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                S.t(
                                    'التبديلات ${me.subsMade} من $subsPerMatch · النوافذ ${me.windowsUsed} من $subWindowsPerMatch',
                                    'Subs ${me.subsMade} of $subsPerMatch · windows ${me.windowsUsed} of $subWindowsPerMatch'),
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: C.cream),
                              ),
                            ),
                            SizedBox(
                              height: 38,
                              child: OutlinedButton(
                                onPressed: (_done || me.subsLeft == 0)
                                    ? null
                                    : () => _openBench(iAmHome),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                      color: (_done || me.subsLeft == 0)
                                          ? C.line
                                          : C.accent),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14),
                                ),
                                child: Text(S.t('تبديل', 'Sub'),
                                    style: ts(
                                        size: 15,
                                        weight: FontWeight.w700,
                                        color: (_done || me.subsLeft == 0)
                                            ? C.muted
                                            : C.accentSoft)),
                              ),
                            ),
                          ],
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
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: _speed == sp ? C.selected : C.surface2,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: _speed == sp ? C.accent : C.line),
                                ),
                                child: Text(S.t('×${sp.round()}', 'x${sp.round()}'),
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
                child: shown.isEmpty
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
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final e = shown[shown.length - 1 - i];
                          return _eventRow(e, ar);
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Row(
                  children: [
                    if (!_done) ...[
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
                            child: Text(
                                S.t('تخطي للنهاية', 'Skip to full time'),
                                style: ts(size: 16, weight: FontWeight.w700)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: GoldButton(
                        label: _done
                            ? S.t('رجوع', 'Back')
                            : S.t('استمرار', 'Carry on'),
                        onTap: () {
                          if (_done) Navigator.of(context).pop();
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
    final isSub = e.type == 'sub';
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
                    weight: (isGoal || isSub)
                        ? FontWeight.w700
                        : FontWeight.w400)),
          ),
        ],
      ),
    );
  }
}

class _PickSheet extends StatelessWidget {
  final String title;
  final List<PlayerPick> players;
  final bool ar;
  const _PickSheet(
      {required this.title, required this.players, required this.ar});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: ts(size: 19, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: players.length,
                itemBuilder: (context, i) {
                  final p = players[i];
                  return GestureDetector(
                    onTap: () => Navigator.of(context).pop(p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: C.rowDivider)),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 40,
                            child: Text('${p.rating}',
                                style: numStyle(size: 15, color: C.accentSoft)),
                          ),
                          Expanded(
                            child: Text(ar ? p.nameAr : p.nameEn,
                                style: ts(size: 16, weight: FontWeight.w600)),
                          ),
                          Text(_groupAr(p.group),
                              style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted)),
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
    );
  }

  String _groupAr(String g) {
    switch (g) {
      case 'GK':
        return S.t('حارس', 'GK');
      case 'DEF':
        return S.t('دفاع', 'DEF');
      case 'MID':
        return S.t('وسط', 'MID');
      default:
        return S.t('هجوم', 'FWD');
    }
  }
}
