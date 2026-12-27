import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/tactics.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// The shape of the team: the plan it plays, and how far up the pitch it
/// wants to live. Everything here is one tap and one slider, nothing else.
class GamePlanScreen extends StatelessWidget {
  const GamePlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    return PageShell(
      current: 'plan',
      title: S.t('خطة اللعب', 'Game plan'),
      subtitleWidget: club == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClubBadge(club: club, size: 16),
                const SizedBox(width: 6),
                Text('${club.name(s.arabic)} · \u2066${s.formationCode}\u2069',
                    style: ts(
                        size: 15, weight: FontWeight.w400, color: C.muted)),
              ],
            ),
      cards: [
        if (s.lineupLocked)
          UiCard(
            CardBox(
              color: C.surface2,
              child: Row(
                children: [
                  const Icon(Icons.lock_outline, color: C.accentSoft, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                        S.t('مقفولة لحد ما تتفرج على الماتش',
                            'Locked until you watch the match'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(
                            size: 15,
                            weight: FontWeight.w700,
                            color: C.accentSoft)),
                  ),
                ],
              ),
            ),
          ),
        UiCard(_preset(s), weight: 1),
        UiCard(_plans(s), weight: 2),
        UiCard(_sliders(context, s), weight: 2),
      ],
    );
  }

  Widget _preset(AppState s) {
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
              Expanded(
                child: Text(S.t('البريسِت الافتراضي', 'Default preset'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 17, weight: FontWeight.w700)),
              ),
              if (!s.onDefaultTactic)
                TextButton(
                  onPressed: s.lineupLocked ? null : s.resetTacticsToPreset,
                  style: TextButton.styleFrom(
                    foregroundColor: C.accentSoft,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                  ),
                  child: Text(S.t('رجّع للبريسِت', 'Reset to preset'),
                      style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            S.t('${s.gamePlan.ar} · $style · $press',
                '${s.gamePlan.en} · $style · $press'),
            maxLines: 2,
            style: ts(size: 15, weight: FontWeight.w600, color: C.cream),
          ),
        ],
      ),
    );
  }

  Widget _plans(AppState s) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('خطط اللعب', 'Game plans')),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final two = box.maxWidth > 420;
              final w = two ? (box.maxWidth - 10) / 2 : box.maxWidth;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final p in gamePlans) SizedBox(width: w, child: _planCard(s, p)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _planCard(AppState s, GamePlan p) {
    final on = p.id == s.plan;
    final locked = s.lineupLocked;
    return IgnorePointer(
      ignoring: locked,
      child: Material(
        color: on ? C.accent.withValues(alpha: 0.18) : C.surface2.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => s.setPlan(p.id),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? C.accent : C.line),
            ),
            child: Opacity(
              opacity: locked ? 0.5 : 1,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(S.t(p.ar, p.en),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(
                              size: 16,
                              weight: FontWeight.w700,
                              color: on ? C.accentSoft : C.cream)),
                    ),
                    if (on)
                      Icon(locked ? Icons.lock_outline : Icons.check_circle,
                          size: 17,
                          color: locked ? C.faint : C.accentSoft),
                  ],
                ),
              ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sliders(BuildContext context, AppState s) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: CardHead(
                      S.t('الضغط والمزاج والإيقاع', 'Pressing, style, tempo'))),
              if (s.lineupLocked)
                const Icon(Icons.lock_outline, size: 16, color: C.faint),
            ],
          ),
          const SizedBox(height: 6),
          IgnorePointer(
            ignoring: s.lineupLocked,
            child: Opacity(
              opacity: s.lineupLocked ? 0.5 : 1,
              child: Column(
              children: [
                _slider(context, S.t('الضغط', 'Pressing'), s.pressSlider, s.setPressSlider),
                _slider(context, S.t('المزاج', 'Style'), s.styleSlider, s.setStyleSlider),
                _slider(context, S.t('الإيقاع', 'Tempo'), s.tempoSlider, s.setTempoSlider),
              ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slider(BuildContext context, String label, int value,
          void Function(int) onChanged) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(label, style: ts(size: 16, weight: FontWeight.w600)),
                const Spacer(),
                Text('$value',
                    style: numStyle(size: 16, weight: FontWeight.w700, color: C.accentSoft)),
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
      );
}
