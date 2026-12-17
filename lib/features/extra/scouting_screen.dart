import 'package:flutter/material.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/scouting.dart';
import '../../widgets/common.dart';

/// Analyst, protection and the training camp for the round being played.
class ScoutingScreen extends StatefulWidget {
  const ScoutingScreen({super.key});
  @override
  State<ScoutingScreen> createState() => _ScoutingScreenState();
}

class _ScoutingScreenState extends State<ScoutingScreen> {
  ScoutReport? _report;
  bool _busy = false;
  String? _note;

  String get _uid => AppState.I.uidOrEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_uid.isEmpty) return;
    final r = await Scouting.I.report(
        scoutUid: _uid, round: AppState.I.currentRound);
    if (!mounted) return;
    setState(() => _report = r);
  }

  Future<void> _sendAnalyst() async {
    final s = AppState.I;
    final f = s.myFixture;
    if (f == null || _busy) return;
    final otherId = f.homeId == s.club?.id ? f.awayId : f.homeId;
    final target = s.clubById(otherId);
    if (target == null) return;
    if (!s.spendGameMoney(Scouting.analystPrice)) {
      setState(() => _note = S.t('الرصيد مش كفاية.', 'Not enough in the club account.'));
      return;
    }
    setState(() => _busy = true);
    final other = await s.uidOfClub(otherId);
    if (other == null) {
      setState(() {
        _busy = false;
        _note = S.t('الخصم مش مدير في اللعبة.', 'That club is not managed by a player.');
      });
      return;
    }
    await Scouting.I.startScout(
        scoutUid: _uid, targetUid: other, round: s.currentRound);
    if (!mounted) return;
    setState(() => _busy = false);
    await _load();
  }

  Future<void> _protect() async {
    final s = AppState.I;
    if (_busy) return;
    if (!s.spendGameMoney(Scouting.protectionPrice)) {
      setState(() => _note = S.t('الرصيد مش كفاية.', 'Not enough in the club account.'));
      return;
    }
    setState(() => _busy = true);
    await Scouting.I.protect(_uid, s.currentRound);
    s.applyProtection(s.currentRound);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = S.t('الحماية اتفعّلت للجولة دي.', 'Protection is on for this round.');
    });
  }

  Future<void> _camp() async {
    final s = AppState.I;
    if (_busy) return;
    if (!s.spendGameMoney(Scouting.campPrice)) {
      setState(() => _note = S.t('الرصيد مش كفاية.', 'Not enough in the club account.'));
      return;
    }
    setState(() => _busy = true);
    await Scouting.I.camp(_uid, s.currentRound);
    s.applyCamp(s.currentRound);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = S.t('الفريق في معسكر للجولة دي.', 'The squad is in camp for this round.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final r = _report;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('محلل الأداء', 'Performance analyst'),
                subtitle: S.t('الجولة ${s.currentRound}', 'Round ${s.currentRound}'),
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
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  children: [
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _action(
                            S.t('ابعت محلل على الخصم', 'Send an analyst'),
                            money(Scouting.analystPrice),
                            _busy || s.budget < Scouting.analystPrice
                                ? null
                                : _sendAnalyst,
                            note: s.budget < Scouting.analystPrice
                                ? S.t('الرصيد أقل من السعر', 'Balance below the price')
                                : null,
                          ),
                          const SizedBox(height: 10),
                          _action(
                            S.t('فعّل الحماية', 'Turn on protection'),
                            money(Scouting.protectionPrice),
                            _busy || s.budget < Scouting.protectionPrice
                                ? null
                                : _protect,
                            note: s.budget < Scouting.protectionPrice
                                ? S.t('الرصيد أقل من السعر', 'Balance below the price')
                                : (s.protectionActive
                                    ? S.t('مفعّلة للجولة ${s.currentRound}',
                                        'On for round ${s.currentRound}')
                                    : null),
                          ),
                          const SizedBox(height: 10),
                          _action(
                            S.t('معسكر تدريبي', 'Training camp'),
                            money(Scouting.campPrice),
                            _busy || s.budget < Scouting.campPrice
                                ? null
                                : _camp,
                            note: s.budget < Scouting.campPrice
                                ? S.t('الرصيد أقل من السعر', 'Balance below the price')
                                : (s.campActive
                                    ? S.t('الفريق في معسكر الجولة ${s.currentRound}',
                                        'In camp for round ${s.currentRound}')
                                    : null),
                          ),
                        ],
                      ),
                    ),
                    if (_note != null) ...[
                      const SizedBox(height: 12),
                      Text(_note!,
                          style: ts(size: 15, weight: FontWeight.w600, color: C.accentSoft)),
                    ],
                    const SizedBox(height: 16),
                    if (r != null)
                      CardBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                switch (r.status) {
                                  ScoutStatus.running =>
                                    S.t('المحلل شغال — التقرير بعد ساعة',
                                        'The analyst is working — report in an hour'),
                                  ScoutStatus.blocked =>
                                    S.t('فشل التجسس — الخصم استخدم تدريبات سرية',
                                        'Scouting failed — the opponent used secret training'),
                                  ScoutStatus.ready =>
                                    S.t('تقرير الخصم', "The opponent's report"),
                                },
                                style: ts(size: 18, weight: FontWeight.w700)),
                            if (r.status == ScoutStatus.ready) ...[
                              const SizedBox(height: 10),
                              _line(S.t('التشكيلة', 'Formation'), r.formation ?? '—'),
                              _line(S.t('التكتيك', 'Tactic'), r.tactic ?? '—'),
                              _line(S.t('الخطة', 'Plan'), r.plan ?? '—'),
                              _line(S.t('الضغط', 'Press'), r.press ?? '—'),
                              _line(S.t('المعسكر', 'Camp'),
                                  r.inCamp ? S.t('في معسكر', 'In camp') : S.t('مفيش', 'No')),
                            ],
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

  Widget _action(String label, String price, VoidCallback? tap,
          {String? note}) =>
      Material(
        color: C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: ts(size: 16, weight: FontWeight.w600)),
                      if (note != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(note,
                              style: ts(size: 15, color: C.muted)),
                        ),
                    ],
                  ),
                ),
                Text(price,
                    style: numStyle(
                        size: 15,
                        color: tap == null ? C.muted : C.accentSoft)),
              ],
            ),
          ),
        ),
      );

  Widget _line(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            SizedBox(
                width: 90,
                child: Text(k, style: ts(size: 15, color: C.muted))),
            Expanded(
                child: Text(v, style: ts(size: 15, weight: FontWeight.w600))),
          ],
        ),
      );
}
