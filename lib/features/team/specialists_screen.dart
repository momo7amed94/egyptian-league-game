import 'package:egyptleague/data/positions.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/responsive.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// Who takes the armband, the penalties, the free kicks and the corners.
class SpecialistsScreen extends StatelessWidget {
  const SpecialistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final roles = AppState.specialistRoles;
    return PageShell(
      current: 'specialists',
      title: S.t('المتخصصين', 'Specialists'),
      subtitle: s.nationalityBonus
          ? S.t('بونص الجنسية شغال', 'Nationality bonus on')
          : S.t('${s.sameNationCount} من نفس الجنسية', '${s.sameNationCount} same nationality'),
      cards: [
        UiCard(_roles(context, s, roles), weight: 2),
        UiCard(_bonus(s), weight: 1),
      ],
    );
  }

  Widget _roles(BuildContext context, AppState s, List<List<String>> roles) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('أدوار الكورة', 'Set pieces')),
          const SizedBox(height: 8),
          for (final role in roles) _row(context, s, role[0], role[1]),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, AppState s, String role, String label) {
    final p = s.specialistPlayer(role);
    return TapRow(
      leading: p == null
          ? Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: C.surface2,
                shape: BoxShape.circle,
                border: Border.all(color: C.line),
              ),
              child: const Icon(Icons.person_add_alt, size: 16, color: C.muted),
            )
          : PlayerAvatar(player: p, size: 34),
      title: S.t(label, _en(role)),
      note: p == null ? S.t('فاضي', 'Empty') : posNameAr(p.posAr, p.pos),
      onTap: s.lineupLocked ? null : () => _pick(context, s, role, label),
      trailing: Text(
        p?.ar ?? S.t('اختار', 'Pick'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft),
      ),
    );
  }

  String _en(String role) => switch (role) {
        'captain' => 'Captain',
        'pens' => 'Penalties',
        'fk' => 'Free kicks',
        'corners' => 'Corners',
        _ => role,
      };

  void _pick(BuildContext context, AppState s, String role, String label) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: R.sheetMaxHeight(context),
        maxWidth: R.sheetMaxWidth(context),
      ),
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Text(S.t(label, _en(role)),
                  style: ts(size: 18, weight: FontWeight.w700)),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  for (final Player p in s.startingXI)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: s.specialists[role] == p.id
                            ? C.accent.withValues(alpha: 0.14)
                            : C.surface2.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            s.setSpecialist(role, p.id);
                            Navigator.of(ctx).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 9),
                            child: Row(
                              children: [
                                RatingPill(rating: s.ratingOf(p), size: 34),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(p.ar,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ts(size: 16, weight: FontWeight.w600)),
                                ),
                                Text(posNameAr(p.posAr, p.pos),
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

  Widget _bonus(AppState s) {
    final on = s.nationalityBonus;
    return CardBox(
      color: on ? C.green.withValues(alpha: 0.10) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(on ? Icons.verified : Icons.groups_2_outlined,
                  size: 20, color: on ? C.green : C.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(S.t('بونص الجنسية', 'Nationality bonus'),
                    style: ts(size: 17, weight: FontWeight.w700)),
              ),
              // The bonus needs six of one nation; the count itself can be
              // higher than six, so the card shows the target, not a number
              // bigger than its own limit.
              Text('${s.sameNationCount > 6 ? 6 : s.sameNationCount}/6',
                  style: numStyle(
                      size: 17,
                      weight: FontWeight.w700,
                      color: on ? C.green : C.muted)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (s.sameNationCount / 6).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: C.surface2,
              valueColor: AlwaysStoppedAnimation(on ? C.green : C.accent),
            ),
          ),
        ],
      ),
    );
  }
}
