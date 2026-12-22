import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/tactics.dart';
import '../../widgets/common.dart';

class TacticsScreen extends StatelessWidget {
  const TacticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) {
              final ref = s.referee;
              return Column(
                children: [
                  ScreenHeader(
                    trailing: const LangToggle(),
                    title: S.t('التكتيك', 'Tactics'),
                    subtitle: club == null
                        ? S.t('بيتحفظ تلقائي', 'Saves automatically')
                        : '${club.name(s.arabic)} · \u2066${s.formationCode}\u2069',
                  ),
                  Expanded(
                    child: IgnorePointer(
                      ignoring: s.lineupLocked,
                      child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      children: [
                        if (s.lineupLocked) ...[
                          Row(
                            children: [
                              const Icon(Icons.lock_outline, color: C.accentSoft, size: 18),
                              const SizedBox(width: 6),
                              Text(S.t('التكتيك والتشكيلة مقفولين', 'Tactics and lineup locked'),
                                  style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (s.lineupWarnings.isNotEmpty) ...[
                          CardBox(
                            color: C.surface2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.warning_amber_rounded,
                                        color: C.accentSoft, size: 20),
                                    const SizedBox(width: 8),
                                    Text(S.t('قبل ما تنزل الملعب', 'Before kick off'),
                                        style: ts(size: 17, weight: FontWeight.w700)),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                for (final w in s.lineupWarnings)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Text(w,
                                        style: ts(
                                            size: 15,
                                            weight: FontWeight.w400,
                                            color: C.cream,
                                            height: 1.45)),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        _presetCard(context, s),
                        const SizedBox(height: 14),
                        _section(S.t('خطة اللعب', 'Game plan'), s.gamePlan.ar),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 132,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: gamePlans.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 10),
                            itemBuilder: (c, i) => _planCard(gamePlans[i]),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _section(S.t('تعليمات الخطوط', 'Line tactics'),
                            S.t('27 تركيبة', '27 combinations')),
                        _lineRow(
                            S.t('الهجوم', 'Attack'), attackTactics, s.lineAttack,
                            s.setLineAttack),
                        const SizedBox(height: 8),
                        _lineRow(S.t('الوسط', 'Midfield'), midfieldTactics,
                            s.lineMid, s.setLineMid),
                        const SizedBox(height: 8),
                        _lineRow(S.t('الدفاع', 'Defence'), defenceTactics,
                            s.lineDef, s.setLineDef),
                        if (_linesClash(s))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _warn(S.t(
                                'الخطوط مش متسقة: الهجوم اهجم بس والوسط بيحمي الدفاع، فيه فراغ بين الخطوط.',
                                'Lines clash: attack only with a protecting midfield leaves a gap.')),
                          ),
                        const SizedBox(height: 18),
                        _section(S.t('الرقابة', 'Marking'),
                            s.marking == 'man'
                                ? S.t('رجل لرجل', 'Man marking')
                                : S.t('منطقة', 'Zonal')),
                        _choiceRow([
                          ['man', S.t('رجل لرجل', 'Man marking')],
                          ['zone', S.t('منطقة', 'Zonal')],
                        ], s.marking, s.setMarking),
                        const SizedBox(height: 18),
                        _section(S.t('مصيدة التسلل', 'Offside trap'),
                            s.offsideTrap ? S.t('شغالة', 'On') : S.t('مقفولة', 'Off')),
                        CardBox(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          // The tile paints on the nearest Material, so it
                          // needs one of its own inside the card.
                          child: Material(
                            color: Colors.transparent,
                            child: SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: s.offsideTrap,
                              activeThumbColor: C.accentSoft,
                              onChanged: s.setOffsideTrap,
                              title: Text(
                                  S.t('شغّل مصيدة التسلل', 'Enable offside trap'),
                                  style: ts(size: 16, weight: FontWeight.w600)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _section(S.t('التدخل', 'Tackling'),
                            tacklingLevels[s.tacklingIndex].ar),
                        _choiceRow([
                          for (final t in tacklingLevels) [t.id, t.ar],
                        ], s.tackling, s.setTackling),
                        const SizedBox(height: 10),
                        _refereeCard(ref, s),
                        const SizedBox(height: 18),
                        _section(
                            S.t('المتخصصون', 'Specialists'),
                            s.nationalityBonus
                                ? S.t('بونص شغال', 'Bonus on')
                                : S.t('${s.sameNationCount} من نفس الجنسية',
                                    '${s.sameNationCount} same nationality')),
                        for (final role in AppState.specialistRoles)
                          _specialistRow(context, role[0], role[1]),
                        if (s.nationalityBonus)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 4),
                            child: _ok(S.t(
                                '6 لاعبين أو أكثر من نفس الجنسية في التشكيلة، وبونص الأداء شغال.',
                                'Six or more players of the same nationality start — performance bonus on.')),
                          ),
                        const SizedBox(height: 14),
                        _section(S.t('الضغط والمزاج والإيقاع', 'Pressing, style, tempo'),
                            ''),
                        _slider(context, S.t('الضغط', 'Pressing'),
                            s.pressSlider, s.setPressSlider),
                        _slider(context, S.t('المزاج', 'Style'), s.styleSlider,
                            s.setStyleSlider),
                        _slider(context, S.t('الإيقاع', 'Tempo'), s.tempoSlider,
                            s.setTempoSlider),
                      ],
                    ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  bool _linesClash(AppState s) =>
      s.lineAttack == 'attack_only' && s.lineMid == 'protect';

  /// البريسِت الافتراضي: خطة وستايل جاهزين، من غير أي ملء لاعبين.
  Widget _presetCard(BuildContext context, AppState s) {
    final style = s.styleSlider >= 60
        ? S.t('هجومي', 'Attacking')
        : (s.styleSlider <= 40 ? S.t('دفاعي', 'Defensive') : S.t('متوازن', 'Balanced'));
    final press = s.pressSlider >= 66
        ? S.t('ضغط عالي', 'High press')
        : (s.pressSlider <= 33 ? S.t('ضغط واطي', 'Low press') : S.t('ضغط متوسط', 'Mid press'));
    return CardBox(
      color: C.surface2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.tune, color: C.accentSoft, size: 20),
              const SizedBox(width: 8),
              Text(S.t('البريسِت الافتراضي', 'Default preset'),
                  style: ts(size: 17, weight: FontWeight.w700)),
              const Spacer(),
              if (!s.onDefaultTactic)
                TextButton(
                  onPressed: s.resetTacticsToPreset,
                  style: TextButton.styleFrom(
                    foregroundColor: C.accentSoft,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 34),
                  ),
                  child: Text(S.t('رجّع للبريسِت', 'Reset to preset'),
                      style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: C.accentSoft)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            S.t(
                '${s.gamePlan.ar} · $style · $press',
                '${s.gamePlan.en} · $style · $press'),
            style: ts(size: 15, weight: FontWeight.w600, color: C.cream),
          ),
          const SizedBox(height: 4),
          Text(
            s.onDefaultTactic
                ? S.t('الفريق بيلعب بالبريسِت ده لو ما غيّرتش حاجة',
                    'The team plays this unless you change it')
                : S.t('غيّرت عن البريسِت', 'Changed from the preset'),
            style: ts(size: 15, weight: FontWeight.w400, color: C.faint),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, String note) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Text(title, style: ts(size: 19, weight: FontWeight.w700)),
            const Spacer(),
            if (note.isNotEmpty)
              Flexible(
                child: Text(note,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
              ),
          ],
        ),
      );

  Widget _planCard(GamePlan p) {
    final s = AppState.I;
    final on = p.id == s.plan;
    return SizedBox(
      width: 208,
      child: Material(
        color: on ? C.accent.withValues(alpha: 0.18) : C.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => s.setPlan(p.id),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: on ? C.accent : C.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.ar,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                        size: 17,
                        weight: FontWeight.w700,
                        color: on ? C.accentSoft : C.cream)),
                const SizedBox(height: 6),
                Expanded(
                  child: Text(p.descAr,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ),
                Text(
                    S.t('${p.goodFormations.length} تشكيلة مناسبة',
                        '${p.goodFormations.length} fitting shapes'),
                    style: ts(size: 15, weight: FontWeight.w600, color: C.accentSoft)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _lineRow(String title, List<LineTactic> opts, String current,
      void Function(String) onPick) {
    return CardBox(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: ts(size: 16, weight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final o in opts)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: _miniChip(o.ar, current == o.id, () => onPick(o.id)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _choiceRow(List<List<String>> opts, String current,
      void Function(String) onPick) {
    return Row(
      children: [
        for (final o in opts)
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: _miniChip(o[1], current == o[0], () => onPick(o[0])),
            ),
          ),
      ],
    );
  }

  Widget _miniChip(String label, bool on, VoidCallback onTap) => Material(
        color: on ? C.accent.withValues(alpha: 0.18) : C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? C.accent : C.line),
            ),
            child: Text(label,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: ts(
                    size: 15,
                    weight: on ? FontWeight.w700 : FontWeight.w400,
                    color: on ? C.accentSoft : C.muted)),
          ),
        ),
      );

  Widget _slider(BuildContext context, String label, int value,
          void Function(int) onChanged) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: CardBox(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(label, style: ts(size: 16, weight: FontWeight.w600)),
                  const Spacer(),
                  Text('$value',
                      style: numStyle(
                          size: 16, weight: FontWeight.w700, color: C.accentSoft)),
                  const SizedBox(width: 8),
                  Text(sliderWord(value),
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 6,
                  activeTrackColor: C.accent,
                  inactiveTrackColor: C.surface2,
                  thumbColor: C.accentSoft,
                ),
                child: Slider(
                  value: value.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  onChanged: (v) => onChanged(v.round()),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _specialistRow(BuildContext context, String role, String label) {
    final s = AppState.I;
    final p = s.specialistPlayer(role);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: ts(size: 16, weight: FontWeight.w600))),
            TextButton(
              onPressed: () => _pickSpecialist(context, role, label),
              child: Text(p?.ar ?? S.t('اختار', 'Pick'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
            ),
          ],
        ),
      ),
    );
  }

  void _pickSpecialist(BuildContext context, String role, String label) {
    final s = AppState.I;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(label, style: ts(size: 19, weight: FontWeight.w700)),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  for (final p in s.startingXI)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: s.specialists[role] == p.id
                            ? C.accent.withValues(alpha: 0.14)
                            : C.surface2.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            s.setSpecialist(role, p.id);
                            Navigator.of(ctx).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                RatingPill(rating: s.ratingOf(p), size: 36),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(p.ar,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ts(size: 16, weight: FontWeight.w600)),
                                ),
                                Text(p.posAr,
                                    style: ts(
                                        size: 15,
                                        weight: FontWeight.w400,
                                        color: C.muted)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ok(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: C.green.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.green.withValues(alpha: 0.4)),
        ),
        child: Text(text, style: ts(size: 15, weight: FontWeight.w600, color: C.green)),
      );

  Widget _refereeCard(RefereeColour ref, AppState s) {
    final cap = tacklingLevels[ref.maxTackle].ar;
    final safe = s.tackleSafe;
    return CardBox(
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: Color(int.parse(ref.hex)),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.t('حكم الماتش الجاي: ${ref.ar}', 'Next referee: ${ref.id}'),
                    style: ts(size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                    S.t('أقصى تدخل آمن معاه: $cap',
                        'Highest safe tackle: $cap'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
              ],
            ),
          ),
          if (!safe)
            Text(S.t('خطر كروت', 'Card risk'),
                style: ts(size: 15, weight: FontWeight.w700, color: C.red)),
        ],
      ),
    );
  }

  Widget _warn(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: C.red.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.red.withValues(alpha: 0.4)),
        ),
        child: Text(text,
            style: ts(size: 15, weight: FontWeight.w600, color: C.red)),
      );
}
