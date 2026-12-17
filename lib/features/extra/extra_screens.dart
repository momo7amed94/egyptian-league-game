import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

String _groupInt(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

int _clubValue(Club c) => c.players.fold<int>(0, (a, p) => a + AppState.I.marketValue(p));

/// 12 — club value
class ClubValueScreen extends StatelessWidget {
  const ClubValueScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = [...s.clubs]..sort((a, b) => _clubValue(b).compareTo(_clubValue(a)));
    final total = rows.fold<int>(0, (a, c) => a + _clubValue(c));
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('قيمة كل فريق', 'Squad value'),
                subtitle: S.t('القيمة السوقية للقايمة', 'Market value of each squad'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(S.t('إجمالي الدوري', 'League total'),
                              style: ts(size: 17, weight: FontWeight.w700)),
                          Text(egp(total),
                              style: numStyle(
                                  size: 20, color: C.accentSoft, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < rows.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: CardBox(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              SizedBox(
                                  width: 26,
                                  child: Text('${i + 1}',
                                      style: numStyle(size: 15, color: C.muted))),
                              SizedBox(
                                width: 108,
                                child: Text(rows[i].name(ar),
                                    maxLines: 2, style: ts(size: 15, weight: FontWeight.w600)),
                              ),
                              const Spacer(),
                              Text(egp(_clubValue(rows[i])),
                                  style: numStyle(size: 16, weight: FontWeight.w700)),
                            ],
                          ),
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

}

class SquadSizeScreen extends StatelessWidget {
  const SquadSizeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = [...s.clubs]..sort((a, b) => b.players.length.compareTo(a.players.length));
    final total = rows.fold<int>(0, (a, c) => a + c.players.length);
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('حجم القوايم', 'Squad sizes'),
                subtitle: S.t('$total لاعب في الدوري', '$total players in the league'),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final c = rows[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CardBox(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 108,
                              child: Text(c.name(ar),
                                  maxLines: 2, style: ts(size: 15, weight: FontWeight.w600)),
                            ),
                            const Spacer(),
                            Text('${c.players.length}',
                                style: numStyle(
                                    size: 16, weight: FontWeight.w700, color: C.accentSoft)),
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
      ),
    );
  }
}

/// 13 — competitiveness
class CompetitivenessScreen extends StatelessWidget {
  const CompetitivenessScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = [...s.clubs]..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final top = rows.first.rating ?? 1;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('مؤشر التنافسية', 'Competitiveness'),
                subtitle: S.t('الأندية بترتيب قوة قوايمها', 'Clubs ranked by squad strength'),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final c = rows[i];
                    final r = c.rating ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CardBox(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SizedBox(
                                  width: 108,
                                  child: Text(c.name(ar),
                                      maxLines: 2, style: ts(size: 15, weight: FontWeight.w600)),
                                ),
                                const Spacer(),
                                Text(r.toStringAsFixed(1),
                                    style: numStyle(
                                        size: 16, weight: FontWeight.w700, color: C.accentSoft)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (r / top).clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: C.line,
                                valueColor: const AlwaysStoppedAnimation<Color>(C.accent),
                              ),
                            ),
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
      ),
    );
  }
}

/// 22 — training
class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key});

  static const _focus = [
    ('GK', 'مدرب الحراس', 'شغل على الحراسة والتصدي'),
    ('DEF', 'مدرب الدفاع', 'شغل على التمركز والقطع'),
    ('MID', 'مدرب الوسط', 'شغل على التمرير والاستحواذ'),
    ('FWD', 'مدرب الهجوم', 'شغل على التسديد والحركة'),
  ];

  Widget _slotRow(BuildContext context, AppState s, int i) {
    final ids = s.trainingSlots[i];
    final names = ids
        .map((id) {
      final p = s.playerById(id);
      if (p == null) return '';
      return s.arabic ? p.ar : p.en;
    })
        .where((n) => n.isNotEmpty)
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _pickPlayers(context, s, i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ids.isEmpty ? C.line : C.accent),
            ),
            child: Row(
              children: [
                Text(S.t('خانة ${i + 1}', 'Slot ${i + 1}'),
                    style: ts(size: 15, weight: FontWeight.w700)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      names.isEmpty
                          ? S.t('فاضية — دوس تحط لاعيبة', 'Empty — tap to add players')
                          : names.join('، '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                          size: 15,
                          weight: FontWeight.w400,
                          color: names.isEmpty ? C.muted : C.cream)),
                ),
                if (names.isNotEmpty)
                  GestureDetector(
                    onTap: () => s.clearTrainingSlots(),
                    child: const Icon(Icons.close, size: 18, color: C.muted),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickPlayers(BuildContext context, AppState s, int slot) async {
    final club = s.club;
    if (club == null) return;
    final players = [...club.players]
      ..sort((a, b) => s.ratingOf(b).compareTo(s.ratingOf(a)));
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      builder: (ctx) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(S.t('لاعيبة خانة ${slot + 1}', 'Players for slot ${slot + 1}'),
                style: ts(size: 18, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final p in players)
              ListTile(
                dense: true,
                title: Text(s.arabic ? p.ar : p.en,
                    style: ts(size: 15, weight: FontWeight.w600)),
                subtitle: Text('${p.posAr} · ${s.ratingOf(p)}',
                    style: ts(size: 15, color: C.muted)),
                trailing: Icon(
                    s.trainingSlots[slot].contains(p.id)
                        ? Icons.check_circle
                        : Icons.add_circle_outline,
                    color: s.trainingSlots[slot].contains(p.id)
                        ? C.accent
                        : C.muted),
                onTap: () {
                  if (s.trainingSlots[slot].contains(p.id)) {
                    s.removeFromTrainingSlot(slot, p.id);
                  } else {
                    s.addToTrainingSlot(slot, p.id);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    final players = [...club.players]..sort((a, b) => s.ratingOf(b).compareTo(s.ratingOf(a)));
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) => Column(
              children: [
                ScreenHeader(
                  trailing: const LangToggle(),
                  title: S.t('التدريب والتطوير', 'Training and development'),
                  subtitle: club.name(s.arabic),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    children: [
                      CardBox(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(S.t('نقاط التطوير', 'Development points'),
                                      style: ts(size: 16, weight: FontWeight.w600)),
                                  const SizedBox(height: 4),
                                  Text(
                                      S.t('بتزيد نقطة بعد كل جولة. اصرفها على أي لاعب.',
                                          'You earn one after every round. Spend it on any player.'),
                                      style: ts(
                                          size: 15,
                                          weight: FontWeight.w400,
                                          color: C.muted)),
                                ],
                              ),
                            ),
                            Text('${s.devPoints}',
                                style: numStyle(
                                    size: 26, weight: FontWeight.w700, color: C.accentSoft)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      CardBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                S.t('جلسات التدريب · 6 خانات',
                                    'Training sessions · 6 slots'),
                                style: ts(size: 18, weight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(
                                S.t(
                                    'حصة كل ساعتين. حط لاعيبة في الخانات — الخانة اللي مفيهاش حد بتطلّع إشعار.',
                                    'A session every two hours. Put players in the slots — an empty set raises a notice.'),
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w400,
                                    color: C.muted,
                                    height: 1.4)),
                            const SizedBox(height: 10),
                            for (var i = 0; i < s.trainingSlots.length; i++)
                              _slotRow(context, s, i),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                          S.t(
                              'المدرب الشغال النهاردة · ملعب التدريب مستوى ${s.trainingLevel} من 3',
                              'Coach at work today · training ground level ${s.trainingLevel} of 3'),
                          style: ts(size: 18, weight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      for (final f in _focus)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: s.trainingFocus == f.$1
                                ? C.accent.withValues(alpha: 0.16)
                                : C.surface.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => s.setTrainingFocus(f.$1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: s.trainingFocus == f.$1
                                          ? C.accent
                                          : C.line),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(f.$2,
                                              style: ts(
                                                  size: 16,
                                                  weight: FontWeight.w700)),
                                          const SizedBox(height: 2),
                                          Text(f.$3,
                                              style: ts(
                                                  size: 15,
                                                  weight: FontWeight.w400,
                                                  color: C.muted)),
                                        ],
                                      ),
                                    ),
                                    if (s.trainingFocus == f.$1)
                                      const Icon(Icons.check_circle,
                                          color: C.accentSoft, size: 20),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Text(S.t('التطوير', 'Develop'),
                          style: ts(size: 18, weight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      for (final p in players.take(12))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: CardBox(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                RatingPill(rating: s.ratingOf(p), size: 40),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.ar,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ts(size: 16, weight: FontWeight.w600)),
                                      Text(
                                          S.t('تطوّر ${s.progress[p.id] ?? 0} من 10',
                                              '${s.progress[p.id] ?? 0} of 10 to next'),
                                          style: ts(
                                              size: 15,
                                              weight: FontWeight.w400,
                                              color: C.muted)),
                                      const SizedBox(height: 2),
                                      Text(
                                          S.t('لياقة \u2066${s.fitnessOf(p)}%\u2069 · مزاج \u2066${s.moraleOf(p)}%\u2069 · أهداف ${s.goalsOf(p)}',
                                              'Fit ${s.fitnessOf(p)}% · Morale ${s.moraleOf(p)}% · Goals ${s.goalsOf(p)}'),
                                          style: ts(
                                              size: 15,
                                              weight: FontWeight.w400,
                                              color: C.muted)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: s.devPoints <= 0
                                      ? null
                                      : () => s.spendDevPoint(p),
                                  icon: const Icon(Icons.add_circle, size: 26),
                                  color: C.accentSoft,
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        S.t('كل تركيز بيطبّق زيادة تدريجية على اللاعيبة بعد كل جولة، وكل 10 نقاط تطوّر بتزوّد تقييم اللاعب واحد. كله بيتحفظ في حسابك.',
                            'Each focus applies steady progress after every round, and every 10 progress points add one to the rating. Everything saves to your account.'),
                        style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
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
}

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    final value = club == null ? 0 : _clubValue(club);
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => _build(context, s, club, value),
    );
  }

  Widget _build(BuildContext context, AppState s, Club? club, int value) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('المالية', 'Finances'),
                subtitle: club?.name(s.arabic) ?? '',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Column(
                        children: [
                          _row(S.t('الخزينة', 'Balance'), egp(s.budget)),
                          const Divider(height: 20, color: C.line),
                          _row(S.t('قيمة القايمة', 'Squad value'), egp(value)),
                          const Divider(height: 20, color: C.line),
                          _row(S.t('دخل التذاكر في الموسم', 'Season gate income'),
                              egp(s.seasonIncome)),
                          const Divider(height: 20, color: C.line),
                          _row(S.t('الرعاية في الموسم', 'Season sponsorship'),
                              egp(s.seasonSponsor)),
                          const Divider(height: 20, color: C.line),
                          _row(S.t('المرتبات المدفوعة', 'Wages paid'), egp(s.seasonWages)),
                          const Divider(height: 20, color: C.line),
                          _row(S.t('صافي الموسم', 'Season net'),
                              egpSigned(s.seasonIncome +
                                  s.seasonSponsor -
                                  s.seasonWages)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('كل جولة', 'Every round'),
                              style: ts(size: 17, weight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          _line(S.t('دخل ماتش على أرضك', 'Home gate'),
                              egpSigned(s.lastMatchIncome)),
                          _line(S.t('رعاية', 'Sponsorship'),
                              egpSigned(s.sponsorIncome)),
                          _line(S.t('مرتبات اللاعيبة', 'Player wages'),
                              egpSigned(-s.roundWages)),
                          const Divider(height: 20, color: C.line),
                          _row(S.t('صافي الجولة', 'Round net'),
                              egpSigned(s.lastMatchIncome +
                                  s.sponsorIncome -
                                  s.roundWages)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('الإيراد والمصروف', 'Income and spending'),
                              style: ts(size: 17, weight: FontWeight.w700)),
                          const SizedBox(height: 12),
                          _bar(
                              S.t('الرعاية', 'Sponsorship'),
                              s.seasonIncome + s.seasonSponsor + s.seasonWages == 0
                                  ? 0
                                  : s.seasonSponsor /
                                      (s.seasonIncome +
                                          s.seasonSponsor +
                                          s.seasonWages)),
                          _bar(
                              S.t('دخل التذاكر', 'Gate income'),
                              s.seasonIncome + s.seasonSponsor + s.seasonWages == 0
                                  ? 0
                                  : s.seasonIncome /
                                      (s.seasonIncome +
                                          s.seasonSponsor +
                                          s.seasonWages)),
                          _bar(
                              S.t('المرتبات', 'Wages'),
                              s.seasonIncome + s.seasonSponsor + s.seasonWages == 0
                                  ? 0
                                  : s.seasonWages /
                                      (s.seasonIncome +
                                          s.seasonSponsor +
                                          s.seasonWages)),
                          const SizedBox(height: 6),
                          Text(
                              S.t('النسب من إجمالي اللي دخل وخرج في الموسم.',
                                  'Share of the money in and out this season.'),
                              style: ts(
                                  size: 15, weight: FontWeight.w400, color: C.muted)),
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

  Widget _bar(String k, double v) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(k, style: ts(size: 15, weight: FontWeight.w600)),
                Text(pct(v * 100),
                    style: numStyle(size: 15, weight: FontWeight.w600, color: C.accentSoft)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: C.line,
                valueColor: const AlwaysStoppedAnimation<Color>(C.accent),
              ),
            ),
          ],
        ),
      );

  Widget _row(String k, String v) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: ts(size: 16, weight: FontWeight.w600)),
          Text(v,
              textDirection: TextDirection.ltr,
              style: numStyle(size: 17, weight: FontWeight.w700, color: C.accentSoft)),
        ],
      );

  Widget _line(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            Text(v,
                textDirection: TextDirection.ltr,
                style: numStyle(size: 15, weight: FontWeight.w600)),
          ],
        ),
      );
}

/// 24 — news
class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final top = [...s.clubs]..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final gap = ((top[0].rating ?? 0) - (top[1].rating ?? 0)).toStringAsFixed(1);
    final items = <(String, String)>[
      (
        S.t('الموسم الجديد بيبدأ من الصفر', 'The new season starts from zero'),
        S.t('21 نادي، 21 جولة، وكل فريق بيلعب مع كل فريق مرة واحدة قبل التقسيم.',
            '21 clubs, 21 rounds, every club meets every other once before the split.')
      ),
      (
        S.t('${top[0].name(ar)} أقوى قايمة في الدوري',
            '${top[0].name(ar)} have the strongest squad'),
        S.t('متوسط تقييم ${top[0].rating?.toStringAsFixed(1)}، أعلى رقم في الموسم.',
            'Squad average ${top[0].rating?.toStringAsFixed(1)}, the highest in the league.')
      ),
      (
        S.t('${top[1].name(ar)} بيطارده', '${top[1].name(ar)} are chasing'),
        S.t('فارق $gap نقطة تقييم بس.', 'Only $gap rating points behind.')
      ),
      (
        S.t('السوق مفتوح', 'The market is open'),
        S.t('تقدر تضم لاعبين من السوق وتقوّي القايمة قبل أول صافرة.',
            'Add players from the market before the first whistle.')
      ),
    ];
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('الأخبار', 'News'),
                subtitle: S.t('جورنال الموسم قبل أول صافرة',
                    'Season paper before the first whistle'),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => CardBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(items[i].$1,
                            style: ts(size: 17, weight: FontWeight.w700, height: 1.3)),
                        const SizedBox(height: 6),
                        Text(items[i].$2,
                            style: ts(
                                size: 15,
                                weight: FontWeight.w400,
                                color: C.muted,
                                height: 1.5)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 29 — stadium (working system: capacity, pitch, training ground)
class StadiumScreen extends StatelessWidget {
  const StadiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final club = s.club;
        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: Column(
                children: [
                  ScreenHeader(
                    title: S.t('الاستاد والمرافق', 'Stadium and facilities'),
                    subtitle: club?.name(s.arabic) ?? '',
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(S.t('السعة', 'Capacity'),
                                  style: ts(size: 16, weight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Text(_groupInt(s.stadiumCapacity),
                                  style: numStyle(
                                      size: 28,
                                      weight: FontWeight.w700,
                                      color: C.accentSoft)),
                              const SizedBox(height: 6),
                              Text(
                                  S.t(
                                      'دخل الماتش الجاي على أرضك: ${egp(s.homeMatchIncome())}',
                                      'Next home gate: ${egp(s.homeMatchIncome())}'),
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted)),
                              if (s.capacityBuildDays > 0)
                                Text(
                                    S.t(
                                        'المدرجات مقفولة لحد ما البناء يخلص (${s.capacityBuildDays} يوم) — مفيش دخل تذاكر',
                                        'Stands closed while building (${s.capacityBuildDays} day) — no gate money'),
                                    style: ts(
                                        size: 15,
                                        weight: FontWeight.w400,
                                        color: C.red)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _facility(
                          context,
                          kind: 'capacity',
                          title: S.t('المدرجات', 'Stands'),
                          effect: S.t('+8,000 مقعد ودخل تذاكر أعلى',
                              '+8,000 seats, more gate money'),
                          days: s.capacityBuildDays,
                        ),
                        _facility(
                          context,
                          kind: 'pitch',
                          title: S.t('أرضية الملعب', 'Pitch'),
                          effect: S.t(
                              'أفضلية الأرض دلوقتي ${pct(s.pitchHomeBoost * 100)} — كل مستوى +2%',
                              'Home edge ${pct(s.pitchHomeBoost * 100)} — +2% per level'),
                          days: s.pitchBuildDays,
                        ),
                        _facility(
                          context,
                          kind: 'training',
                          title: S.t('ملاعب التدريب', 'Training ground'),
                          effect: S.t(
                              'جودة التدريب ${pct((s.trainingQuality - 1) * 100)} أعلى — كل مستوى +10%',
                              'Training quality ${pct((s.trainingQuality - 1) * 100)} higher — +10% per level'),
                          days: s.trainingBuildDays,
                        ),
                        const SizedBox(height: 6),
                        CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(S.t('الحساب', 'The books'),
                                  style: ts(size: 16, weight: FontWeight.w600)),
                              const SizedBox(height: 8),
                              _kv(S.t('رصيد النادي', 'Club balance'), egp(s.budget)),
                              _kv(S.t('دخل الموسم من التذاكر', 'Season gate income'),
                                  egp(s.seasonIncome)),
                              _kv(S.t('آخر ماتش على أرضك', 'Last home gate'),
                                  egp(s.lastMatchIncome)),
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
      },
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
                child: Text(k,
                    style:
                        ts(size: 15, weight: FontWeight.w400, color: C.muted))),
            Text(v, style: numStyle(size: 16, weight: FontWeight.w600)),
          ],
        ),
      );

  Widget _facility(BuildContext context,
      {required String kind,
      required String title,
      required String effect,
      required int days}) {
    final s = AppState.I;
    final level = s.levelOf(kind);
    final maxed = level >= 3;
    final building = days > 0;
    final cost = maxed ? 0 : s.costOf(kind);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: ts(size: 16, weight: FontWeight.w700)),
                ),
                Text(S.t('مستوى $level من 3', 'Level $level of 3'),
                    style: ts(size: 15, weight: FontWeight.w600, color: C.accentSoft)),
              ],
            ),
            const SizedBox(height: 4),
            Text(effect,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                      maxed
                          ? S.t('وصل لأقصى مستوى', 'Fully upgraded')
                          : building
                              ? S.t('قيد الإنشاء — فاضل $days يوم', 'Building — $days day left')
                              : S.t('التكلفة ${egp(cost)}', 'Costs ${egp(cost)}'),
                      style: ts(
                          size: 15,
                          weight: FontWeight.w600,
                          color: building ? C.muted : C.cream)),
                ),
                if (!maxed && !building)
                  GestureDetector(
                    onTap: () {
                      final err = s.startUpgrade(kind);
                      final msg = switch (err) {
                        'MONEY' => S.t('الرصيد مش كفاية', 'Not enough money'),
                        'BUSY' => S.t('فيه بناء شغال — استنى يخلص',
                            'One build at a time — wait for it'),
                        'MAX' => S.t('وصل لأقصى مستوى', 'Fully upgraded'),
                        _ => S.t('بدأ البناء', 'Building started'),
                      };
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(msg),
                        backgroundColor: C.surface2,
                      ));
                    },
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: s.canUpgrade(kind) ? C.selected : C.surface2,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: s.canUpgrade(kind) ? C.accent : C.line),
                      ),
                      child: Text(S.t('طوّر', 'Upgrade'),
                          style: ts(
                              size: 15,
                              weight: FontWeight.w700,
                              color: s.canUpgrade(kind) ? C.accentSoft : C.muted)),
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
