import 'package:flutter/material.dart';
import 'package:egypt_engine/economy.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/scouting.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import 'coach_tools_screen.dart';
import 'scouting_screen.dart';

/// What the club can buy with its own money: the camp, the secret training,
/// the analyst, the doctor and the lawyer. Every button works; the ones the
/// balance cannot cover answer with «الفلوس مش كفاية».
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  String? _note;

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return PageShell(
      current: 'store',
      title: S.t('المتجر', 'Store'),
      subtitle: egp(s.budget),
      body: Column(
        children: [
          if (_note != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: C.red.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: C.red.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 17, color: C.red),
                  const SizedBox(width: 8),
                  Text(_note!, style: ts(size: 15, weight: FontWeight.w700, color: C.red)),
                ],
              ),
            ),
          Expanded(
            child: CardColumns(cards: [
              UiCard(_camp(s), weight: 1),
              UiCard(_protection(s), weight: 1),
              UiCard(_analyst(s), weight: 1),
              UiCard(_doctor(s), weight: 1.2),
              UiCard(_lawyer(s), weight: 1.2),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _item({
    required IconData icon,
    required String title,
    required String price,
    required String note,
    required VoidCallback onTap,
    bool warn = false,
  }) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: C.accentDeep,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: C.accentSoft),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 17, weight: FontWeight.w700)),
                    Text(note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: numStyle(
                        size: 17,
                        weight: FontWeight.w700,
                        color: warn ? C.red : C.accentSoft)),
              ),
              SizedBox(
                width: 96,
                child: GoldButton(label: S.t('اشتري', 'Buy'), onTap: onTap),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _camp(AppState s) => _item(
        icon: Icons.holiday_village_outlined,
        title: S.t('معسكر تدريبي', 'Training camp'),
        note: S.t('+25% في الماتش الجاي', '+25% in the next match'),
        price: egp(s.campPriceNow),
        warn: s.budget < s.campPriceNow,
        onTap: () {
          final code = s.startCamp();
          setState(() => _note = code == 'MONEY'
              ? S.t('الفلوس مش كفاية', 'Not enough money')
              : (code == 'LIMIT' ? S.t('خلصت مرات الموسم', 'No uses left this season') : null));
        },
      );

  Widget _protection(AppState s) => _item(
        icon: Icons.shield_moon_outlined,
        title: S.t('التدريب السري', 'Secret training'),
        note: S.t('+2.5% ويمنع المحلل', '+2.5% and blocks the analyst'),
        price: egp(Scouting.protectionPrice),
        warn: s.budget < Scouting.protectionPrice,
        onTap: () async {
          final ok = await Scouting.I.protect(s.uidOrEmpty, s.currentRound);
          if (!mounted) return;
          setState(() => _note = ok ? null : S.t('الفلوس مش كفاية', 'Not enough money'));
        },
      );

  Widget _analyst(AppState s) => _item(
        icon: Icons.insights_outlined,
        title: S.t('محلل الأداء', 'Performance analyst'),
        note: S.t('تقرير عن الخصم', 'A report on the opponent'),
        price: egp(Scouting.analystPrice),
        warn: s.budget < Scouting.analystPrice,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ScoutingScreen(focus: 'analyst')),
        ),
      );

  Widget _doctor(AppState s) => _item(
        icon: Icons.medical_services_outlined,
        title: S.t('الطبيب', 'Doctor'),
        note: S.t('باقي ${s.doctorLeft} مرات', '${s.doctorLeft} uses left'),
        price: egp(Economy.doctorPrice),
        warn: s.budget < Economy.doctorPrice,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CoachToolsScreen(focus: 'doctor')),
        ),
      );

  Widget _lawyer(AppState s) => _item(
        icon: Icons.gavel_outlined,
        title: S.t('المحامي', 'Lawyer'),
        note: S.t('باقي ${s.lawyerLeft} مرات', '${s.lawyerLeft} uses left'),
        price: egp(Economy.lawyerPrice),
        warn: s.budget < Economy.lawyerPrice,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CoachToolsScreen(focus: 'lawyer')),
        ),
      );
}
