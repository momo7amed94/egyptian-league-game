import 'package:egyptleague/data/positions.dart';
import '../../core/clock.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

/// The scout: the second way to sign a player. Two criteria, an hour, and he
/// comes back with three names.
class ScoutScreen extends StatefulWidget {
  const ScoutScreen({super.key});

  @override
  State<ScoutScreen> createState() => _ScoutScreenState();
}

class _ScoutScreenState extends State<ScoutScreen> {
  Timer? _timer;
  String _group = 'ALL';
  int _minRating = 70;
  int? _maxAge;
  int? _maxValue;
  String _nat = 'ALL';
  int? _clubId;
  String? _note;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _groupLabel(String g) {
    switch (g) {
      case 'GK':
        return S.t('حراس', 'GK');
      case 'DEF':
        return S.t('دفاع', 'DEF');
      case 'MID':
        return S.t('وسط', 'MID');
      case 'FWD':
        return S.t('هجوم', 'FWD');
    }
    return S.t('الكل', 'All');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final running = s.scoutRunning;
    final ready = s.scoutReady;
    final left = s.scoutEndsAt?.difference(appNow());
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ScreenShell(
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                  ScreenHeader(
                title: S.t('السكاوت', 'Scout'),
                subtitle: S.t(
                  '',
                  'Two criteria, one hour, three names',
                ),
              ),
                  Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    Text(
                      S.t('رصيد النادي', 'Club balance'),
                      style: ts(size: 15, color: C.muted),
                    ),
                    const Spacer(),
                    Text(
                      money(s.budget),
                      style: numStyle(
                        size: 18,
                        weight: FontWeight.w700,
                        color: C.accentSoft,
                      ),
                    ),
                  ],
                ),
              ),
              ],
            ),
            body: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  children: [
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.t('المركز', 'Position'),
                            style: ts(
                              size: 16,
                              weight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final g in [
                                'ALL',
                                'GK',
                                'DEF',
                                'MID',
                                'FWD',
                              ])
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 6,
                                    ),
                                    child: _chip(
                                      _groupLabel(g),
                                      _group == g,
                                      running
                                          ? null
                                          : () => setState(() => _group = g),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            S.t('أقل تقييم', 'Minimum rating'),
                            style: ts(size: 16, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final r in [60, 70, 75, 80])
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 6,
                                    ),
                                    child: _chip(
                                      '\u2066$r\u2069',
                                      _minRating == r,
                                      running
                                          ? null
                                          : () =>
                                                setState(() => _minRating = r),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            S.t('أقصى سن', 'Maximum age'),
                            style: ts(size: 16, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          _chipRow([
                            (
                              S.t('أي سن', 'Any'),
                              _maxAge == null,
                              () => setState(() => _maxAge = null),
                            ),
                            for (final a in [23, 26, 29, 32])
                              (
                                '\u2066$a\u2069',
                                _maxAge == a,
                                () => setState(() => _maxAge = a),
                              ),
                          ], running),
                          const SizedBox(height: 14),
                          Text(
                            S.t('أقصى سعر', 'Maximum price'),
                            style: ts(size: 16, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          _chipRow([
                            (
                              S.t('أي سعر', 'Any'),
                              _maxValue == null,
                              () => setState(() => _maxValue = null),
                            ),
                            for (final v in [1000000, 3000000, 6000000])
                              (
                                money(v),
                                _maxValue == v,
                                () => setState(() => _maxValue = v),
                              ),
                          ], running),
                          const SizedBox(height: 14),
                          Text(
                            S.t('الجنسية', 'Nationality'),
                            style: ts(size: 16, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          _chipRow([
                            (
                              S.t('الكل', 'Any'),
                              _nat == 'ALL',
                              () => setState(() => _nat = 'ALL'),
                            ),
                            (
                              S.t('مصري', 'Egyptian'),
                              _nat == 'EG',
                              () => setState(() => _nat = 'EG'),
                            ),
                            (
                              S.t('أجنبي', 'Foreign'),
                              _nat == 'FOREIGN',
                              () => setState(() => _nat = 'FOREIGN'),
                            ),
                          ], running),
                          const SizedBox(height: 16),
                          GoldButton(
                            label: running
                                ? S.t('السكاوت شغال', 'The scout is out')
                                : S.t(
                                    'ابعت السكاوت — ${money(AppState.scoutPrice)}',
                                    'Send the scout — ${money(AppState.scoutPrice)}',
                                  ),
                            onTap: running
                                ? null
                                : () {
                                    final err = s.sendScout(
                                      group: _group,
                                      minRating: _minRating,
                                      maxAge: _maxAge,
                                      maxValue: _maxValue,
                                      nat: _nat,
                                      clubId: _clubId,
                                    );
                                    setState(() {
                                      _note = err == 'MONEY'
                                          ? S.t(
                                              'الرصيد مش كفاية.',
                                              'Not enough in the club account.',
                                            )
                                          : (err == 'BUSY'
                                                ? S.t(
                                                    'السكاوت لسه بره.',
                                                    'The scout is still out.',
                                                  )
                                                : (err == 'EMPTY'
                                                      ? S.t(
                                                          'مفيش لاعبين خالص — رجّعنا الفلوس.',
                                                          'No players at all — your money is back.',
                                                        )
                                                      : null));
                                    });
                                  },
                          ),
                        ],
                      ),
                    ),
                    if (running && left != null) ...[
                      const SizedBox(height: 14),
                      CardBox(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.schedule,
                              size: 20,
                              color: C.accentSoft,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              S.t(
                                'بيرجع بعد ${_clock(left)}',
                                'Back in ${_clock(left)}',
                              ),
                              style: numStyle(
                                size: 17,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_note != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _note!,
                        style: ts(
                          size: 15,
                          weight: FontWeight.w600,
                          color: C.accentSoft,
                        ),
                      ),
                    ],
                    if (ready) ...[
                      const SizedBox(height: 16),
                      SectionTitle(S.t('اللي لقاه', 'What he found')),
                      const SizedBox(height: 8),
                      if (s.scoutIds.isEmpty)
                        CardBox(
                          child: Text(
                            S.t(
                              'مفيش لاعب بالمواصفات دي.',
                              'No player fits those criteria.',
                            ),
                            style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted,
                            ),
                          ),
                        )
                      else
                        for (final id in [...s.scoutIds])
                          _row(context, s, id, ar),
                    ],
                  ],
                ),
          ),
        ),
      ),
    );
  }

  String _clock(Duration d) {
    if (d.isNegative) return '0:00';
    final m = d.inMinutes;
    final sec = d.inSeconds % 60;
    return '$m:${sec.toString().padLeft(2, '0')}';
  }

  /// One line of chips for a criterion: a blank option first, then the values.
  Widget _chipRow(List<(String, bool, VoidCallback)> items, bool running) {
    return Row(
      children: [
        for (final it in items)
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: _chip(it.$1, it.$2, running ? null : it.$3),
            ),
          ),
      ],
    );
  }

  Widget _chip(String label, bool on, VoidCallback? onTap) {
    return Material(
      color: on ? C.accent.withValues(alpha: 0.16) : C.surface2,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? C.accent : C.line),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(
              size: 15,
              weight: on ? FontWeight.w700 : FontWeight.w400,
              color: on ? C.accentSoft : C.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AppState s, String id, bool ar) {
    final p = s.playerById(id);
    if (p == null) return const SizedBox.shrink();
    final from = s.clubOfPlayer(id);
    final fee = s.scoutFeeFor(p);
    final enough = s.budget >= fee;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        child: Row(
          children: [
            PlayerAvatar(player: p, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ar ? p.ar : p.en,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  ClubNameLine(
                    '${ar ? posNameAr(p.posAr, p.pos) : p.pos} · ${from?.name(ar) ?? ''} · ${s.ratingOf(p)}',
                    club: from,
                    badgeSize: 14,
                    maxLines: 1,
                    style: ts(
                      size: 15,
                      weight: FontWeight.w400,
                      color: C.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  money(fee),
                  style: numStyle(
                    size: 15,
                    color: enough ? C.accentSoft : C.muted,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: enough
                      ? () async {
                          final err = await s.signScoutedSafely(id);
                          if (!mounted) return;
                          setState(() {
                            _note = switch (err) {
                              'MONEY' => S.t(
                                'الرصيد مش كفاية.',
                                'Not enough in the club account.',
                              ),
                              'FULL' => S.t(
                                'الفريق كامل.',
                                'The squad is full.',
                              ),
                              'ASKED' => S.t(
                                'طلبك راح لنادي اللاعب — بيتم لما يقبله',
                                'The request went to his club and waits for them',
                              ),
                              'FAILED' => S.t(
                                'الطلب مابعتش، جرّب تاني',
                                'The request did not go through',
                              ),
                              _ => S.t('اتعاقد.', 'Signed.'),
                            };
                          });
                        }
                      : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: C.selected,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: enough ? C.accent : C.line),
                    ),
                    child: Text(
                      S.t('تعاقد', 'Sign'),
                      style: ts(
                        size: 15,
                        weight: FontWeight.w700,
                        color: enough ? C.accentSoft : C.muted,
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
