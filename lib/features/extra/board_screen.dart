import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/board.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// The board's season objectives and how the board rates the manager — item 27.
class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key});

  static (String, Color, IconData) _mood(BoardMood m) => switch (m) {
        BoardMood.delighted =>
          (S.t('مبسوط جدًا', 'Delighted'), const Color(0xFF68299E), Icons.sentiment_very_satisfied),
        BoardMood.pleased =>
          (S.t('مبسوط', 'Pleased'), const Color(0xFFB071E8), Icons.sentiment_satisfied),
        BoardMood.calm =>
          (S.t('هادي', 'Calm'), const Color(0xFFF2C230), Icons.sentiment_neutral),
        BoardMood.worried =>
          (S.t('قلقان', 'Worried'), const Color(0xFFF2C230), Icons.sentiment_dissatisfied),
        BoardMood.angry =>
          (S.t('زعلان', 'Angry'), const Color(0xFFF0A6A6), Icons.sentiment_very_dissatisfied),
      };

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) {
      return PageShell(
        current: 'board',
        title: S.t('البورد', 'The board'),
        cards: [UiCard(CardBox(child: Text(notYet(), style: ts(size: 15))))],
      );
    }
    final rank = s.rankOf(club.id);
    final row = s.table.where((r) => r.clubId == club.id).firstOrNull;
    final report = boardReport(
      rank: rank,
      points: row?.points ?? 0,
      roundsPlayed: s.currentRound,
      cupRound: s.cupRound,
      budget: s.budget,
    );
    final (moodAr, moodColor, moodIcon) = _mood(report.mood);

    return PageShell(
      current: 'board',
      title: S.t('البورد', 'The board'),
      subtitle: S.t('${report.met} من ${report.objectives.length} أهداف',
          '${report.met} of ${report.objectives.length} objectives'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: CardColumns(
        maxColumns: 1,
        cards: [
          UiCard(_header(report, moodAr, moodColor, moodIcon)),
          UiCard(_objectives(s, report)),
          UiCard(_rating(report, moodColor)),
        ],
      ),
        ),
      ),
    );
  }

  Widget _header(BoardReport r, String moodAr, Color color, IconData icon) {
    return CardBox(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color.withValues(alpha: 0.26), color.withValues(alpha: 0.12)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Icon(icon, size: 26, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.t('حالة الإدارة', 'Board mood'),
                        style: ts(size: 18, weight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(moodAr,
                        style: ts(size: 14, weight: FontWeight.w700, color: color)),
                  ],
                ),
              ),
              Text('${r.score}%',
                  style: numStyle(size: 26, weight: FontWeight.w900, color: color)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _objectives(AppState s, BoardReport r) {
    return CardBox(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('أهداف الموسم', 'Season objectives'),
              style: ts(size: 18, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          for (final o in r.objectives) _objectiveRow(s, o),
        ],
      ),
    );
  }

  Widget _objectiveRow(AppState s, BoardObjective o) {
    final ok = o.done;
    final color = ok ? C.green : const Color(0xFFF0A6A6);
    final club = s.club;
    final rank = club == null ? 0 : s.rankOf(club.id);
    final value = switch (o.id) {
      'rank' => rank == 0 ? '—' : '$rank',
      'cup' => ok ? S.t('وصل', 'Reached') : S.t('لسه', 'Not yet'),
      'money' => ok ? S.t('مفيش دين', 'No debt') : S.t('عليه دين', 'In debt'),
      _ => '${o.value} / ${o.target}',
    };
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: ok ? const Color(0xFF1F2A24) : const Color(0xFF281E37),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: ok ? const Color(0xFF3A5C46) : const Color(0xFF433F44)),
      ),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.cancel, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(s.arabic ? o.titleAr : o.titleEn,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 15, weight: FontWeight.w700)),
          ),
          const SizedBox(width: 6),
          Text(value,
              style: numStyle(size: 15, weight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }

  Widget _rating(BoardReport r, Color color) {
    return CardBox(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('تقييم الإدارة', 'Board rating'),
              style: ts(size: 18, weight: FontWeight.w800)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Container(
              height: 22,
              color: const Color(0xFF281E37),
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: (r.score / 100).clamp(0.02, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [color.withValues(alpha: 0.85), color]),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
              S.t('${r.met} أهداف اتحققت من ${r.objectives.length}',
                  '${r.met} of ${r.objectives.length} met'),
              style: ts(size: 13, weight: FontWeight.w600, color: C.muted)),
        ],
      ),
    );
  }
}
