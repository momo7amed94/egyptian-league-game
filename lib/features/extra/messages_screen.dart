import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/notifications.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import '../../app.dart' show screenForRoute;

/// The inbox: everything the game has told the manager this round, each row
/// opening the screen it belongs to.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  List<GameNotice> _inbox(AppState s) {
    final out = <GameNotice>[];
    final short = 11 - s.startingXI.length;
    if (short > 0) out.add(GameNotices.missingPlayers(short));
    if (s.readyTrainingCount > 0) out.add(GameNotices.emptyTraining());
    final f = s.myFixture;
    if (f != null) {
      final other = s.clubById(f.homeId == s.club?.id ? f.awayId : f.homeId);
      if (other != null) {
        out.add(GameNotices.kickoff(
            other.name(true), other.name(false)));
      }
    }
    if (s.scoutReady) out.add(GameNotices.scoutedBy('${s.currentRound}'));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final rows = _inbox(s);
    return PageShell(
      current: 'messages',
      title: S.t('الرسايل', 'Messages'),
      subtitle: S.t('${rows.length} رسالة', '${rows.length} messages'),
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
          CardHead(S.t('الوارد', 'Inbox'), note: '${rows.length}'),
          const SizedBox(height: 6),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(S.t('مفيش رسايل', 'No messages'),
                  style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ),
          for (final n in rows)
            TapRow(
              leading: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: C.accentDeep,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.notifications_none, size: 18, color: C.accentSoft),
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
          StatTile(S.t('المكافآت المستنية', 'Rewards waiting'), '${s.claimableRewards}'),
          const SizedBox(height: 8),
          StatTile(S.t('جلسات التدريب', 'Training sessions'), '${s.readyTrainingCount}'),
        ],
      ),
    );
  }
}
