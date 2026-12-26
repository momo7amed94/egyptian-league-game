import 'package:flutter/material.dart';
import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import 'package:egypt_engine/missions.dart';
import '../../widgets/common.dart';

/// Missions and achievements: what the season asks for and the money it pays.
class MissionsScreen extends StatefulWidget {
  const MissionsScreen({super.key});

  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) {
              final all = s.missions;
              final list = all
                  .where((m) => m.def.group ==
                      (_tab == 0 ? MissionGroup.mission : MissionGroup.achievement))
                  .toList();
              final open = claimableCount(all);
              final readyMoney = all
                  .where((m) => m.claimable)
                  .map((m) => m.def.reward)
                  .fold<int>(0, (a, b) => a + b);
              return ScreenShell(
              header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ScreenHeader(
                    title: S.t('المهام والمكافآت', 'Missions & rewards'),
                    subtitle: open > 0
                        ? S.t(
                            '${rewardsReadyAr(open)} · ${egpExact(readyMoney)}',
                            '$open reward${open == 1 ? '' : 's'} ready · ${egpExact(readyMoney)}')
                        : S.t('كل المكافآت المتاحة اتستلمت',
                            'All available rewards collected'),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _tabBtn(0, S.t('مهام الموسم', 'Season missions'), all),
                        const SizedBox(width: 8),
                        _tabBtn(1, S.t('إنجازات', 'Achievements'), all),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12)
                    ],
                  ),
                  body: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      children: [
                        _purse(s, all),
                        const SizedBox(height: 14),
                        for (final m in list) ...[
                          _missionCard(s, m),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            );
            },
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(int i, String label, List<MissionView> all) {
    final active = _tab == i;
    final open = all
        .where((m) =>
            m.claimable &&
            m.def.group ==
                (i == 0 ? MissionGroup.mission : MissionGroup.achievement))
        .length;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _tab = i),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? C.selected : C.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? C.accent : C.cardBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: ts(
                      size: 15,
                      weight: FontWeight.w700,
                      color: active ? C.accentSoft : C.muted)),
              if (open > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: C.accent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text('$open',
                      style: ts(
                          size: 15, weight: FontWeight.w700, color: C.cream)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _purse(AppState s, List<MissionView> all) {
    final earned = claimedTotal(all);
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.t('الرصيد', 'Budget'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                const SizedBox(height: 3),
                Text(egp(s.budget), style: numStyle(size: 18, color: C.cream)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.t('مستلم من المهام', 'Collected'),
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                const SizedBox(height: 3),
                Text(egpExact(earned), style: numStyle(size: 18, color: C.green)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _missionCard(AppState s, MissionView m) {
    final ar = s.arabic;
    final reward = m.def.reward;
    return CardBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      color: m.claimable ? C.surface2 : C.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                m.claimed
                    ? Icons.verified
                    : (m.done ? Icons.redeem : Icons.flag_outlined),
                size: 20,
                color: m.claimed
                    ? C.green
                    : (m.done ? C.accentSoft : C.faint),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(ar ? m.def.titleAr : m.def.titleEn,
                    style: ts(size: 17, weight: FontWeight.w700)),
              ),
              Text(egp(reward),
                  style: numStyle(
                      size: 16,
                      color: m.claimed ? C.faint : C.accentSoft)),
            ],
          ),
          const SizedBox(height: 6),
          Text(ar ? m.def.descAr : m.def.descEn,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: m.ratio,
                    minHeight: 7,
                    backgroundColor: C.bg,
                    valueColor: AlwaysStoppedAnimation(
                        m.done ? C.green : C.accentSoft),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // keep "done / target" reading left to right inside Arabic
              Text('\u2066${m.progress} / ${m.def.target}\u2069',
                  style: numStyle(size: 15, color: C.muted)),
            ],
          ),
          if (m.claimable) ...[
            const SizedBox(height: 12),
            GoldButton(
              label: S.t('استلم ${egp(reward)}', 'Collect ${egp(reward)}'),
              onTap: () {
                final err = s.claimMission(m.def.id);
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(
                        S.t('مش قادر أستلم المكافأة دلوقتي',
                            'Could not collect the reward now'),
                        style: ts(size: 15, color: C.cream)),
                    backgroundColor: C.surface2,
                  ));
                }
              },
            ),
          ] else if (m.claimed) ...[
            const SizedBox(height: 10),
            Text(S.t('اتستلمت', 'Collected'),
                style: ts(size: 15, weight: FontWeight.w600, color: C.green)),
          ],
        ],
      ),
    );
  }
}
