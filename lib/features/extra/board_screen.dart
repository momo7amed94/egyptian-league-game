import '../../core/clock.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/board.dart';
import '../../data/board_advice.dart';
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
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final club = s.club;
        if (club == null) {
          return PageShell(
            current: 'board',
            title: S.t('\u0627\u0644\u0628\u0648\u0631\u062f', 'The board'),
            cards: [UiCard(CardBox(child: Text(notYet(), style: ts(size: 15))))],
          );
        }
        if (s.resigned) return _resigned(s);
        final ar = s.arabic;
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
        // The president repeats one line a day, and only a line the game can
        // back with a fact. With nothing to say the bubble stays quiet.
        final lines = s.boardAdviceLines;
        final now = appNow();
        final day = now.difference(DateTime(now.year, 1, 1)).inDays;
        final advice = lines.isEmpty ? null : lines[day % lines.length];
        return PageShell(
          current: 'board',
          title: S.t('\u0627\u0644\u0628\u0648\u0631\u062f', 'The board'),
          subtitle: S.t(
              '${report.met} \u0645\u0646 ${report.objectives.length} \u0623\u0647\u062f\u0627\u0641',
              '${report.met} of ${report.objectives.length} objectives'),
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  // The page centres itself: the room and its rating on one
                  // side, the objectives on the other, both hugging what they
                  // hold instead of stretching to the bottom of the screen.
                  child: Center(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 320,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _boardRoom(context, s, ar, advice),
                              const SizedBox(height: 10),
                              _rating(report, moodColor),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _header(report, moodAr, moodColor, moodIcon),
                              const SizedBox(height: 10),
                              _objectives(s, report),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The room: the president in the middle with an adviser on each side, his
  /// line of the day above them, and the way out in the bottom corner.
  Widget _boardRoom(
      BuildContext context, AppState s, bool ar, BoardAdvice? advice) {
    // The panel keeps the height of what it holds: the line of the day, the
    // three figures, and the way out.
    return Align(
      alignment: AlignmentDirectional.topCenter,
      child: CardBox(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bubble(advice, ar),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: _figure(Icons.groups_2_outlined,
                      S.t('\u0645\u0633\u062a\u0634\u0627\u0631', 'Adviser'), 40, C.muted),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: _figure(Icons.account_balance_outlined,
                      S.t('\u0627\u0644\u0631\u0626\u064a\u0633', 'President'), 58,
                      C.accentSoft,
                      highlight: true),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: _figure(Icons.groups_2_outlined,
                      S.t('\u0645\u0633\u062a\u0634\u0627\u0631', 'Adviser'), 40, C.muted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.bottomRight,
              child: SizedBox(
                height: 34,
                child: TextButton.icon(
                  onPressed: () => _confirmResign(context, s),
                  icon: const Icon(Icons.logout,
                      size: 15, color: Color(0xFFF0A6A6)),
                  label: Text(
                      S.t('\u0627\u0633\u062a\u0642\u0627\u0644\u0629', 'Resign'),
                      style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: const Color(0xFFF0A6A6))),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    backgroundColor: const Color(0x22F0A6A6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                      side: const BorderSide(color: Color(0x66F0A6A6)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(BoardAdvice? advice, bool ar) {
    final text = advice == null
        ? S.t('\u0645\u0641\u064a\u0634 \u062c\u062f\u064a\u062f \u0627\u0644\u0646\u0647\u0627\u0631\u062f\u0647', 'Nothing new today')
        : (ar ? advice.textAr : advice.textEn);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2036),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: C.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_quote, size: 15, color: C.accentSoft),
              const SizedBox(width: 5),
              Text(S.t('\u0627\u0644\u0631\u0626\u064a\u0633', 'The president'),
                  style: ts(
                      size: 15, weight: FontWeight.w700, color: C.accentSoft)),
            ],
          ),
          const SizedBox(height: 6),
          Text(text,
              style: ts(size: 15, weight: FontWeight.w400, height: 1.5)),
        ],
      ),
    );
  }

  Widget _figure(IconData icon, String label, double size, Color tone,
      {bool highlight = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tone.withValues(alpha: highlight ? 0.22 : 0.10),
            border: Border.all(
                color: tone.withValues(alpha: highlight ? 0.75 : 0.35),
                width: highlight ? 2 : 1),
          ),
          child: Icon(icon,
              size: size * 0.5, color: highlight ? C.accentSoft : C.muted),
        ),
        const SizedBox(height: 4),
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: ts(
                  size: 15,
                  weight: FontWeight.w700,
                  color: highlight ? C.cream : C.muted)),
        ),
      ],
    );
  }

  Future<void> _confirmResign(BuildContext context, AppState s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface2,
        title: Text(S.t('\u0627\u0633\u062a\u0642\u0627\u0644\u0629', 'Resign'),
            style: ts(size: 18, weight: FontWeight.w800)),
        content: Text(
          S.t(
            '\u0644\u0648 \u0627\u0633\u062a\u0642\u0644\u062a \u0647\u062a\u0633\u064a\u0628 \u0627\u0644\u0646\u0627\u062f\u064a\u060c \u0648\u0645\u0634 \u0647\u062a\u0642\u062f\u0631 \u062a\u062e\u062a\u0627\u0631 \u0646\u0627\u062f\u064a \u062a\u0627\u0646\u064a \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0645\u0648\u0633\u0645. \u0627\u0644\u062f\u0648\u0631\u064a \u0628\u064a\u0643\u0645\u0644 \u0645\u0646 \u063a\u064a\u0631\u0643.',
            'If you resign you leave the club, and you cannot take another club this season. The league carries on without you.',
          ),
          style: ts(size: 15, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.t('\u0625\u0644\u063a\u0627\u0621', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              S.t('\u0627\u0633\u062a\u0642\u0627\u0644\u0629', 'Resign'),
              style: const TextStyle(color: Color(0xFFF0A6A6)),
            ),
          ),
        ],
      ),
    );
    if (ok == true) s.resign();
  }

  Widget _resigned(AppState s) {
    final ar = s.arabic;
    final club = s.club;
    return PageShell(
      current: 'board',
      title: S.t('\u0627\u0644\u0628\u0648\u0631\u062f', 'The board'),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: CardBox(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClubBadge(club: club, size: 64),
                const SizedBox(height: 12),
                Text(
                  S.t('\u0627\u0633\u062a\u0642\u0644\u062a \u0645\u0646 ${s.resignedClubTitle(ar)}',
                      'You resigned from ${s.resignedClubTitle(ar)}'),
                  textAlign: TextAlign.center,
                  style: ts(size: 20, weight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  S.t(
                    '\u0627\u0644\u062f\u0648\u0631\u064a \u0648\u0627\u0644\u0645\u0648\u0633\u0645 \u0645\u0643\u0645\u0644\u064a\u0646 \u0645\u0646 \u063a\u064a\u0631\u0643\u060c \u0648\u0645\u0641\u064a\u0634 \u0646\u0627\u062f\u064a \u062a\u0627\u0646\u064a \u062a\u062e\u062a\u0627\u0631\u0647 \u0641\u064a \u0646\u0641\u0633 \u0627\u0644\u0645\u0648\u0633\u0645.',
                    'The league and the season carry on without you, and there is no other club to take this season.',
                  ),
                  textAlign: TextAlign.center,
                  style: ts(size: 15, height: 1.5, color: C.muted),
                ),
              ],
            ),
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
                        style: ts(size: 15, weight: FontWeight.w700, color: color)),
                  ],
                ),
              ),
              Text('\u2066${r.score}%\u2069',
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
      _ => '\u2066${o.value} / ${o.target}\u2069',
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
              style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
        ],
      ),
    );
  }
}
