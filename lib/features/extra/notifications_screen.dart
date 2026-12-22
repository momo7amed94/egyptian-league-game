import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/notifications.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import '../../app.dart' show screenForRoute;

/// The round's alerts: the squad, the training, the money and the match that
/// is coming. Each one opens the screen it belongs to.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  List<GameNotice> _alerts(AppState s) {
    final out = <GameNotice>[];
    final short = 11 - s.startingXI.length;
    if (short > 0) out.add(GameNotices.missingPlayers(short));
    if (s.readyTrainingCount > 0) out.add(GameNotices.emptyTraining());
    final f = s.myFixture;
    if (f != null) {
      final other = s.clubById(f.homeId == s.club?.id ? f.awayId : f.homeId);
      if (other != null) {
        out.add(GameNotices.kickoff(other.name(true), other.name(false)));
      }
    }
    if (s.scoutReady) out.add(GameNotices.scoutedBy('${s.currentRound}'));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final rows = _alerts(s);
    return PageShell(
      current: 'notifications',
      title: S.t('الإشعارات', 'Notifications'),
      subtitle: S.t('${rows.length} إشعار', '${rows.length} alerts'),
      cards: [
        UiCard(_list(context, rows), weight: 3),
        UiCard(_round(s), weight: 1),
      ],
    );
  }

  Widget _list(BuildContext context, List<GameNotice> rows) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('اللي محتاج منك حاجة', 'Waiting on you'), note: '${rows.length}'),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(S.t('مفيش إشعارات', 'Nothing to show'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ),
          for (final n in rows)
            TapRow(
              leading: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF281E37),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.notifications_active,
                    size: 18, color: Color(0xFFB071E8)),
              ),
              title: AppState.I.arabic ? n.titleAr : n.titleEn,
              note: AppState.I.arabic ? n.bodyAr : n.bodyEn,
              onTap: () {
                final screen = screenForRoute(n.route);
                if (screen != null) {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _round(AppState s) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHead(S.t('الجولة', 'Round')),
          const SizedBox(height: 10),
          StatTile(S.t('الحالية', 'Current'),
              '\u2066${s.currentRound}/${AppState.leagueRounds}\u2069'),
          const SizedBox(height: 8),
          StatTile(S.t('المكافآت', 'Rewards'), '${s.claimableRewards}'),
          const SizedBox(height: 8),
          StatTile(S.t('جلسات جاهزة', 'Sessions ready'), '${s.readyTrainingCount}'),
        ],
      ),
    );
  }
}
