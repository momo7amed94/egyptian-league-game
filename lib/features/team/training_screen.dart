import 'package:egyptleague/data/positions.dart';
import '../../core/clock.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../core/responsive.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Six coaches, one player each. A session runs on its own clock, costs a
/// slice of the player's value, and pays out the moment it ends whether the
/// app was open or not.
class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key});

  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = AppState.I;
      s.settleTraining();
      if (mounted) setState(() {});
    });
    AppState.I.settleTraining();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _coachName(String g) {
    switch (g) {
      case 'GK':
        return S.t('مدرب الحراس', 'Goalkeeping coach');
      case 'DEF':
        return S.t('مدرب الدفاع', 'Defence coach');
      case 'MID':
        return S.t('مدرب الوسط', 'Midfield coach');
      case 'FWD':
        return S.t('مدرب الهجوم', 'Attack coach');
    }
    return S.t('مدرب إضافي', 'Extra coach');
  }

  String _countdown(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final sec = d.inSeconds % 60;
    return '$h:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    final now = appNow();
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ScreenShell(
              header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ScreenHeader(
                trailing: const LangToggle(),
                title: S.t('التدريب', 'Training'),
                subtitle: S.t(
                    'ملاعب التدريب — مستوى ${s.trainingLevel} من 3',
                    'Training ground — level ${s.trainingLevel} of 3'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    Text(S.t('رصيد النادي', 'Club balance'),
                        style: ts(size: 15, color: C.muted)),
                    const Spacer(),
                    Text(money(s.budget),
                        style: numStyle(
                            size: 18,
                            weight: FontWeight.w700,
                            color: C.accentSoft)),
                  ],
                ),
              )
                    ],
                  ),
                  body: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  children: [
                    for (var i = 0; i < 6; i++) ...[
                      _slotCard(context, s, i, now),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
            ),
        ),
      ),
    );
  }

  Widget _slotCard(BuildContext context, AppState s, int i, DateTime now) {
    final locked = i >= s.trainingSlotsAvailable;
    final x = s.sessions[i];
    final coach = AppState.coachGroups[i];
    if (locked) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: C.surface.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.line),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_outline, size: 18, color: C.muted),
            const SizedBox(width: 10),
            Text(_coachName(coach),
                style: ts(size: 16, weight: FontWeight.w600, color: C.muted)),
            const Spacer(),
            Text('${i + 1}',
                style: numStyle(size: 15, color: C.muted)),
          ],
        ),
      );
    }
    if (x == null) {
      return Material(
        color: C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          key: ValueKey('train-slot-$i'),
          onTap: () => _pick(context, s, i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: C.surface2,
                    border: Border.all(color: C.line),
                  ),
                  child: const Icon(Icons.add, size: 22, color: C.muted),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_coachName(coach),
                          style: ts(size: 16, weight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(S.t('اختار لاعب', 'Pick a player'),
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.accentSoft)),
                    ],
                  ),
                ),
                Text(_countdown(s.sessionLength),
                    style: numStyle(size: 15, color: C.muted)),
              ],
            ),
          ),
        ),
      );
    }

    final p = s.playerById(x.playerId);
    final total = x.endsAt.difference(x.startedAt).inSeconds;
    final left = x.endsAt.difference(now).inSeconds;
    final progress = total <= 0
        ? 1.0
        : ((total - left) / total).clamp(0.0, 1.0).toDouble();
    final canCancel = !x.settled &&
        now.difference(x.startedAt) <= const Duration(minutes: 5);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: x.settled ? C.green : C.accent),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 54,
                  height: 54,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 3,
                    backgroundColor: C.surface2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                        x.settled ? C.green : C.accentSoft),
                  ),
                ),
                PlayerAvatar(player: p, size: 42),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                          p == null
                              ? '—'
                              : (s.arabic ? p.ar : p.en),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(size: 16, weight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 6),
                    if (x.gainedRating)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: C.green.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: C.green),
                        ),
                        child: Text('+1',
                            style: numStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: C.green)),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                    '${p == null ? '' : (s.arabic ? posNameAr(p.posAr, p.pos) : p.pos)} · ${p == null ? '' : s.ratingOf(p)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                const SizedBox(height: 2),
                Text(
                    x.settled
                        ? S.t('خلصت · +${x.points} نقطة',
                            'Done · +${x.points} points')
                        : _countdown(x.endsAt.difference(now)),
                    style: numStyle(
                        size: 15,
                        weight: FontWeight.w700,
                        color: x.settled ? C.green : C.accentSoft)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (x.settled)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => s.claimTraining(i),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: C.green.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.green),
                ),
                child: Text(S.t('استلم', 'Collect'),
                    style: ts(
                        size: 15, weight: FontWeight.w700, color: C.green)),
              ),
            )
          else if (canCancel)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (s.cancelTraining(i)) setState(() {});
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: C.surface2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.line),
                ),
                child: Text(S.t('إلغاء', 'Cancel'),
                    style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _pick(BuildContext context, AppState s, int slot) async {
    final club = s.club;
    if (club == null) return;
    final coach = AppState.coachGroups[slot];
    final pool = [...club.players]
      ..sort((a, b) => s.ratingOf(b).compareTo(s.ratingOf(a)));
    final list = coach == 'ANY'
        ? pool
        : pool.where((p) => p.grp == coach).toList();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: R.sheetMaxHeight(context),
        maxWidth: R.sheetMaxWidth(context),
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Row(
                children: [
                  Text(_coachName(coach),
                      style: ts(size: 19, weight: FontWeight.w700)),
                  const Spacer(),
                  Text(_countdown(s.sessionLength),
                      style: numStyle(size: 15, color: C.muted)),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                itemCount: list.length,
                itemBuilder: (c, i) {
                  final p = list[i];
                  final hurt = s.injured(p.id);
                  final busy = s.sessions
                      .any((x) => x != null && !x.claimed && x.playerId == p.id);
                  final cost = s.sessionCostFor(p);
                  final enough = s.budget >= cost;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: C.surface2.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: hurt || busy || !enough
                            ? null
                            : () async {
                                final err = s.startTraining(slot, p);
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                if (!mounted) return;
                                setState(() {});
                                if (err != null) {
                                  final msg = switch (err) {
                                    'MONEY' => S.t('الرصيد مش كفاية.',
                                        'Not enough in the club account.'),
                                    'INJURED' => S.t('لاعب مصاب.',
                                        'The player is injured.'),
                                    'BUSY' => S.t('اللاعب في جلسة.',
                                        'The player is already training.'),
                                    _ => S.t('مش متاح دلوقتي.',
                                        'Not available right now.'),
                                  };
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: C.surface2,
                                      content: Text(msg,
                                          style: ts(
                                              size: 15,
                                              weight: FontWeight.w600)),
                                    ),
                                  );
                                }
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 10),
                          child: Row(
                            children: [
                              PlayerAvatar(player: p, size: 46),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.arabic ? p.ar : p.en,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ts(
                                            size: 16, weight: FontWeight.w600)),
                                    const SizedBox(height: 2),
                                    Text(
                                        '${s.arabic ? posNameAr(p.posAr, p.pos) : p.pos} · ${s.ratingOf(p)} · ${S.t('تقدّم', 'progress')} ${s.trainPoints[p.id] ?? 0}/100',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ts(
                                            size: 15,
                                            weight: FontWeight.w400,
                                            color: C.muted)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(money(cost),
                                      style: numStyle(
                                          size: 15,
                                          color: enough ? C.accentSoft : C.red)),
                                  const SizedBox(height: 2),
                                  Text(
                                      hurt
                                          ? S.t('مصاب', 'Injured')
                                          : (busy
                                              ? S.t('في جلسة', 'Training')
                                              : '+${s.sessionPointsFor(p)}'),
                                      style: ts(
                                          size: 15,
                                          weight: FontWeight.w400,
                                          color: C.muted)),
                                ],
                              ),
                            ],
                          ),
                        ),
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
}
