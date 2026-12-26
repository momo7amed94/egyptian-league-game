import '../../core/clock.dart';
import 'package:flutter/material.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/scouting.dart';
import '../../data/tactics.dart';
import '../../widgets/common.dart';
import 'coach_tools_screen.dart';
import '../../widgets/opponent_analysis.dart';

/// Analyst, protection and the training camp for the round being played.
class ScoutingScreen extends StatefulWidget {
  /// 'analyst' shows only the analyst, 'protection' only the secret training.
  final String? focus;
  const ScoutingScreen({super.key, this.focus});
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
      scoutUid: _uid,
      round: AppState.I.currentRound,
    );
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
      setState(
        () =>
            _note = S.t('الرصيد مش كفاية.', 'Not enough in the club account.'),
      );
      return;
    }
    setState(() => _busy = true);
    final other = await s.uidOfClub(otherId);
    if (other == null) {
      // A club the game runs itself: the analyst works locally, same price
      // and same hour, and the report is the club's real plan.
      final err = s.startAiScout(otherId);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _note = err == 'MONEY'
            ? S.t('الرصيد مش كفاية.', 'Not enough in the club account.')
            : null;
      });
      return;
    }
    await Scouting.I.startScout(
      scoutUid: _uid,
      targetUid: other,
      round: s.currentRound,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    await _load();
  }

  Future<void> _protect() async {
    final s = AppState.I;
    if (_busy) return;
    if (!s.spendGameMoney(Scouting.protectionPrice)) {
      setState(
        () =>
            _note = S.t('الرصيد مش كفاية.', 'Not enough in the club account.'),
      );
      return;
    }
    setState(() => _busy = true);
    await Scouting.I.protect(_uid, s.currentRound);
    s.applyProtection(s.currentRound);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = S.t(
        'الحماية اتفعّلت للجولة دي.',
        'Protection is on for this round.',
      );
    });
  }

  Future<void> _camp() async {
    final s = AppState.I;
    if (_busy) return;
    if (!s.spendGameMoney(Scouting.campPrice)) {
      setState(
        () =>
            _note = S.t('الرصيد مش كفاية.', 'Not enough in the club account.'),
      );
      return;
    }
    setState(() => _busy = true);
    await Scouting.I.camp(_uid, s.currentRound);
    s.applyCamp(s.currentRound);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = S.t(
        'الفريق في معسكر للجولة دي.',
        'The squad is in camp for this round.',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final r = _report;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ScreenShell(
              header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ScreenHeader(
                title: widget.focus == 'protection'
                    ? S.t('التدريب السري', 'Secret training')
                    : S.t('محلل الأداء', 'Performance analyst'),
                subtitle: S.t(
                  'الجولة ${s.currentRound}',
                  'Round ${s.currentRound}',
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
              )
                    ],
                  ),
                  body: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  children: [
                    if (widget.focus != 'protection') _opponentCard(s),
                    if (widget.focus != 'protection') const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.focus == null || widget.focus == 'analyst')
                          _action(
                            S.t('ابعت محلل على الخصم', 'Send an analyst'),
                            money(Scouting.analystPrice),
                            _busy ? null : _sendAnalyst,
                            note: s.budget < Scouting.analystPrice
                                ? S.t(
                                    'الرصيد أقل من السعر',
                                    'Balance below the price',
                                  )
                                : null,
                          ),
                          if (widget.focus == null || widget.focus == 'protection')
                          const SizedBox(height: 10),
                          if (widget.focus == null || widget.focus == 'protection')
                          _action(
                            S.t('فعّل الحماية', 'Turn on protection'),
                            money(Scouting.protectionPrice),
                            _busy ? null : _protect,
                            note: s.budget < Scouting.protectionPrice
                                ? S.t(
                                    'الرصيد أقل من السعر',
                                    'Balance below the price',
                                  )
                                : (s.protectionActive
                                      ? S.t(
                                          'مفعّلة للجولة ${s.currentRound}',
                                          'On for round ${s.currentRound}',
                                        )
                                      : null),
                          ),
                          if (widget.focus == null) ...[
                          const SizedBox(height: 10),
                          _action(
                            S.t('معسكر تدريبي', 'Training camp'),
                            money(Scouting.campPrice),
                            _busy ? null : _camp,
                            note: s.budget < Scouting.campPrice
                                ? S.t(
                                    'الرصيد أقل من السعر',
                                    'Balance below the price',
                                  )
                                : (s.campActive
                                      ? S.t(
                                          'الفريق في معسكر الجولة ${s.currentRound}',
                                          'In camp for round ${s.currentRound}',
                                        )
                                      : null),
                          ),
                          ],
                        ],
                      ),
                    ),
                    if (s.aiScoutEndsAt != null) ...[
                      const SizedBox(height: 14),
                      _aiReportCard(s),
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
                    const SizedBox(height: 12),
                    GoldButton(
                      label: S.t(
                        'أدوات المدرب: المعسكر والطبيب والمحامي',
                        "The coach's tools: camp, doctor, lawyer",
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CoachToolsScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (r != null)
                      CardBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(switch (r.status) {
                              ScoutStatus.running => S.t(
                                'المحلل شغال — التقرير بعد ساعة',
                                'The analyst is working — report in an hour',
                              ),
                              ScoutStatus.blocked => S.t(
                                'فشل التجسس — الخصم استخدم تدريبات سرية',
                                'Scouting failed — the opponent used secret training',
                              ),
                              ScoutStatus.ready => S.t(
                                'تقرير الخصم',
                                "The opponent's report",
                              ),
                            }, style: ts(size: 18, weight: FontWeight.w700)),
                            if (r.status == ScoutStatus.ready) ...[
                              const SizedBox(height: 10),
                              _line(
                                S.t('التشكيلة', 'Formation'),
                                r.formation ?? '—',
                              ),
                              _line(S.t('التكتيك', 'Tactic'), r.tactic ?? '—'),
                              _line(S.t('الخطة', 'Plan'), r.plan ?? '—'),
                              _line(S.t('الضغط', 'Press'), r.press ?? '—'),
                              _line(
                                S.t('المعسكر', 'Camp'),
                                r.inCamp
                                    ? S.t('في معسكر', 'In camp')
                                    : S.t('مفيش', 'No'),
                              ),
                              if (s.myFixture != null && s.club != null)
                                _analysis(
                                  s,
                                  s.clubById(
                                    s.myFixture!.homeId == s.club!.id
                                        ? s.myFixture!.awayId
                                        : s.myFixture!.homeId,
                                  )!,
                                  human: false,
                                ),
                            ],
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

  /// The report on a club the game runs itself, once the hour is up.
  Widget _aiReportCard(AppState s) {
    final club = s.clubById(s.aiScoutClub);
    final a = s.aiClubOf(s.aiScoutClub);
    final ready = s.aiScoutReady;
    final left = s.aiScoutEndsAt!.difference(appNow());
    final mins = left.inMinutes < 0 ? 0 : left.inMinutes;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (club != null) ClubBadge(club: club, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  S.t(
                    'تقرير ${club?.name(true) ?? ''}',
                    'Report on ${club?.name(false) ?? ''}',
                  ),
                  style: ts(size: 18, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!ready)
            Text(
              S.t(
                'المحلل شغال — فاضل ${mins ~/ 60}:${(mins % 60).toString().padLeft(2, '0')}',
                'The analyst is working — ${mins ~/ 60}:${(mins % 60).toString().padLeft(2, '0')} to go',
              ),
              style: numStyle(size: 16, color: C.accentSoft),
            )
          else ...[
            _line(S.t('التشكيلة', 'Formation'), a?.formation ?? '—'),
            _line(S.t('الخطة', 'Plan'), _planName(a?.plan)),
            _line(
              S.t('المعسكر', 'Camp'),
              (a?.inCamp ?? false)
                  ? S.t('في معسكر', 'In camp')
                  : S.t('مفيش', 'No'),
            ),
            _line(
              S.t('ملعب التدريب', 'Training ground'),
              S.t(
                'مستوى ${a?.trainingLevel ?? 0} من 3',
                'level ${a?.trainingLevel ?? 0} of 3',
              ),
            ),
            _line(S.t('قوة الفريق', 'Squad rating'), rating1(club?.rating)),
            if (club != null) _analysis(s, club, human: false),
          ],
        ],
      ),
    );
  }

  /// The opponent's numbers the app already holds.
  Widget _analysis(AppState s, Club club, {required bool human}) {
    final weak = s.weakestLineOf(club, human: human);
    final (ar, en) = switch (weak.name) {
      'DEF' => ('الدفاع', 'the back line'),
      'MID' => ('الوسط', 'the middle'),
      _ => ('الهجوم', 'the front line'),
    };
    return OpponentAnalysis(
      strongest: [
        for (final p in s.strongestOf(club))
          (name: s.arabic ? p.ar : p.en, rating: p.rating ?? 0),
      ],
      weakestLineAr: ar,
      weakestLineEn: en,
      weakestValue: weak.value,
      depthGap: s.depthGapOf(club),
      squadSize: club.players.length,
    );
  }

  String _planName(String? id) {
    for (final p in gamePlans) {
      if (p.id == id) return S.t(p.ar, p.en);
    }
    return '—';
  }

  /// Who is next, where he sits in the table and what he did in his last five
  /// matches — the part of the analyst's work that needs no payment.
  Widget _opponentCard(AppState s) {
    final f = s.myFixture;
    final me = s.club;
    if (f == null || me == null) {
      return CardBox(
        child: Text(
          S.t('مفيش ماتش جاي.', 'No match coming up.'),
          style: ts(size: 16, weight: FontWeight.w400, color: C.muted),
        ),
      );
    }
    final otherId = f.homeId == me.id ? f.awayId : f.homeId;
    final opp = s.clubById(otherId);
    if (opp == null) return const SizedBox.shrink();
    final form = <(int, int, int)>[];
    for (final fx in s.schedule) {
      if (fx.homeId != opp.id && fx.awayId != opp.id) continue;
      final r = s.results[fx.id];
      if (r == null) continue;
      final home = fx.homeId == opp.id;
      form.add((
        fx.round,
        home ? r.homeGoals : r.awayGoals,
        home ? r.awayGoals : r.homeGoals,
      ));
    }
    form.sort((a, b) => a.$1.compareTo(b.$1));
    final last = form.length <= 5 ? form : form.sublist(form.length - 5);
    final rank = s.rankOf(opp.id);
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.t('الخصم الجاي', 'Next opponent'),
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ClubBadge(club: opp, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      opp.name(s.arabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(size: 19, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      S.t(
                        'الترتيب ${rank == 0 ? '—' : rank} · تقييم الفريق ${rating1(opp.rating)}',
                        'Rank ${rank == 0 ? '—' : rank} · squad rating ${rating1(opp.rating)}',
                      ),
                      style: ts(
                        size: 15,
                        weight: FontWeight.w400,
                        color: C.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            S.t('آخر 5 ماتشات', 'Last five'),
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
          const SizedBox(height: 6),
          if (last.isEmpty)
            Text(
              S.t('لسه مفيش ماتشات.', 'No matches yet.'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
            )
          else
            Row(
              children: [
                for (final m in last)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (m.$2 > m.$3
                                    ? C.green
                                    : (m.$2 == m.$3 ? C.muted : C.red))
                                .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              (m.$2 > m.$3
                                      ? C.green
                                      : (m.$2 == m.$3 ? C.muted : C.red))
                                  .withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        '${m.$2}-${m.$3}',
                        style: numStyle(
                          size: 15,
                          weight: FontWeight.w700,
                          color: m.$2 > m.$3
                              ? C.green
                              : (m.$2 == m.$3 ? C.muted : C.red),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          _analysis(s, opp, human: false),
        ],
      ),
    );
  }

  Widget _action(
    String label,
    String price,
    VoidCallback? tap, {
    String? note,
  }) => Material(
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
                  Text(label, style: ts(size: 16, weight: FontWeight.w600)),
                  if (note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(note, style: ts(size: 15, color: C.muted)),
                    ),
                ],
              ),
            ),
            Text(
              price,
              style: numStyle(
                size: 15,
                color: tap == null ? C.muted : C.accentSoft,
              ),
            ),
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
          child: Text(k, style: ts(size: 15, color: C.muted)),
        ),
        Expanded(
          child: Text(v, style: ts(size: 15, weight: FontWeight.w600)),
        ),
      ],
    ),
  );
}
