import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/tactics.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// The fine print of the plan: how each line behaves, how the team marks, how
/// hard it tackles, and the referee who will be watching.
class DetailedTacticsScreen extends StatelessWidget {
  const DetailedTacticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return PageShell(
      current: 'details',
      title: S.t('التعديلات التفصيلية', 'Detailed tactics'),
      subtitle: s.gamePlan.ar,
      cards: [
        if (s.lineupLocked)
          UiCard(
            CardBox(
              color: C.surface2,
              child: Row(
                children: [
                  const Icon(Icons.lock_outline, color: C.accentSoft, size: 18),
                  const SizedBox(width: 8),
                  Text(S.t('التكتيك والتشكيلة مقفولين', 'Tactics and lineup locked'),
                      style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
                ],
              ),
            ),
          ),
        if (s.lineupWarnings.isNotEmpty) UiCard(_warnings(s), weight: 1.4),
        UiCard(_lines(s), weight: 2),
        UiCard(_marking(s), weight: 1.6),
        UiCard(_referee(s), weight: 1.2),
      ],
    );
  }

  Widget _warnings(AppState s) => _WarningsCard(s);

  Widget _lines(AppState s) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('تعليمات الخطوط', 'Line tactics')),
          const SizedBox(height: 10),
          IgnorePointer(
            ignoring: s.lineupLocked,
            child: Column(
              children: [
                _lineRow(S.t('الهجوم', 'Attack'), attackTactics, s.lineAttack,
                    s.setLineAttack),
                const SizedBox(height: 8),
                _lineRow(S.t('الوسط', 'Midfield'), midfieldTactics, s.lineMid,
                    s.setLineMid),
                const SizedBox(height: 8),
                _lineRow(S.t('الدفاع', 'Defence'), defenceTactics, s.lineDef,
                    s.setLineDef),
              ],
            ),
          ),
          if (_linesClash(s))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _warn(S.t(
                  'الخطوط مش متسقة: الهجوم اهجم بس والوسط بيحمي الدفاع، فيه فراغ بين الخطوط.',
                  'Lines clash: attack only with a protecting midfield leaves a gap.')),
            ),
        ],
      ),
    );
  }

  bool _linesClash(AppState s) =>
      s.lineAttack == 'attack_only' && s.lineMid == 'protect';

  Widget _lineRow(String title, List<LineTactic> opts, String current,
      void Function(String) onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: ts(size: 16, weight: FontWeight.w700)),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final o in opts)
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: _chip(S.t(o.ar, o.en), current == o.id, () => onPick(o.id)),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _marking(AppState s) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('الرقابة والتدخل', 'Marking and tackling')),
          const SizedBox(height: 10),
          IgnorePointer(
            ignoring: s.lineupLocked,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (final o in [
                      ['man', S.t('رجل لرجل', 'Man marking')],
                      ['zone', S.t('منطقة', 'Zonal')],
                    ])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: _chip(o[1], s.marking == o[0], () => s.setMarking(o[0])),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final t in tacklingLevels)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: _chip(S.t(t.ar, t.en), s.tackling == t.id,
                              () => s.setTackling(t.id)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(S.t('مصيدة التسلل', 'Offside trap'),
                          style: ts(size: 16, weight: FontWeight.w600)),
                    ),
                    Switch(
                      value: s.offsideTrap,
                      activeThumbColor: C.accentSoft,
                      onChanged: s.setOffsideTrap,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _referee(AppState s) {
    final ref = s.referee;
    final cap = tacklingLevels[ref.maxTackle].ar;
    final safe = s.tackleSafe;
    return CardBox(
      child: Row(
        children: [
          Container(
            width: 18,
            height: 40,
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(S.t('أقصى تدخل آمن معاه: $cap', 'Highest safe tackle: $cap'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

  Widget _chip(String label, bool on, VoidCallback onTap) => Material(
        color: on ? C.accent.withValues(alpha: 0.18) : C.surface2.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 44,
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

  Widget _warn(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: C.red.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.red.withValues(alpha: 0.4)),
        ),
        child: Text(text, style: ts(size: 15, weight: FontWeight.w600, color: C.red)),
      );
}


/// The lineup warning as one line the manager reads in a second: how much the
/// eleven loses, and how many players are out of position. The long lines are
/// still there, one tap away.
class _WarningsCard extends StatefulWidget {
  final AppState s;
  const _WarningsCard(this.s);

  @override
  State<_WarningsCard> createState() => _WarningsCardState();
}

class _WarningsCardState extends State<_WarningsCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final out = s.outOfPlace;
    final total = s.lineupPenalty;
    final head = S.t(
        'نقص ${total.toStringAsFixed(1)} في قوة الفريق — '
        '${arPlayer(out.length)} في غير مركزهم',
        'Minus ${total.toStringAsFixed(1)} team strength — '
        '${out.length} players out of position');
    return CardBox(
      color: C.surface2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: C.accentSoft, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(head,
                        style: ts(
                            size: 15,
                            weight: FontWeight.w600,
                            height: 1.35)),
                  ),
                  Icon(_open ? Icons.expand_less : Icons.expand_more,
                      size: 20, color: C.muted),
                ],
              ),
            ),
          ),
          if (_open) ...[
            const SizedBox(height: 8),
            for (final w in s.lineupWarnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(w,
                    style:
                        ts(size: 15, weight: FontWeight.w400, height: 1.45)),
              ),
          ],
        ],
      ),
    );
  }
}
