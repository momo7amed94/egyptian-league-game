import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../core/theme.dart';

/// The analyst's read on a squad, from numbers the app already holds: the
/// strongest men, the weakest line and how thin the bench is. Plain values in,
/// so the section can be rendered and checked on its own.
class OpponentAnalysis extends StatelessWidget {
  final List<({String name, int rating})> strongest;
  final String weakestLineAr;
  final String weakestLineEn;
  final double weakestValue;
  final int depthGap;
  final int squadSize;

  const OpponentAnalysis({
    super.key,
    required this.strongest,
    required this.weakestLineAr,
    required this.weakestLineEn,
    required this.weakestValue,
    required this.depthGap,
    required this.squadSize,
  });

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: ts(
              size: 15,
              weight: FontWeight.w400,
              color: C.muted,
            ).copyWith(decoration: TextDecoration.none),
          ),
        ),
        Text(
          value,
          style: numStyle(
            size: 16,
            color: C.accentSoft,
          ).copyWith(decoration: TextDecoration.none),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          S.t('أقوى لاعبين', 'Strongest players'),
          style: ts(
            size: 15,
            weight: FontWeight.w400,
            color: C.muted,
          ).copyWith(decoration: TextDecoration.none),
        ),
        const SizedBox(height: 6),
        for (final p in strongest)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                      size: 16,
                      weight: FontWeight.w600,
                    ).copyWith(decoration: TextDecoration.none),
                  ),
                ),
                Text(
                  '${p.rating}',
                  style: numStyle(
                    size: 16,
                    color: C.accentSoft,
                  ).copyWith(decoration: TextDecoration.none),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
          S.t('نقاط الضعف', 'Weak points'),
          style: ts(
            size: 15,
            weight: FontWeight.w400,
            color: C.muted,
          ).copyWith(decoration: TextDecoration.none),
        ),
        const SizedBox(height: 6),
        _row(
          S.t('أضعف خط', 'Weakest line'),
          S.t(
            '$weakestLineAr · ${weakestValue.toStringAsFixed(1)}',
            '$weakestLineEn · ${weakestValue.toStringAsFixed(1)}',
          ),
        ),
        _row(
          S.t('بعيدين عن الأساسي', 'Far from the eleven'),
          S.t('$depthGap لاعب', '$depthGap players'),
        ),
        _row(
          S.t('حجم القايمة', 'Squad size'),
          S.t('$squadSize لاعب', '$squadSize players'),
        ),
      ],
    );
  }
}
