import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// The club's own record: everything the game logged for this club, newest
/// first, grouped by day and season. The rows are the stored ClubEvent
/// entries — the screen adds nothing to them.
class ClubLogScreen extends StatefulWidget {
  const ClubLogScreen({super.key});

  @override
  State<ClubLogScreen> createState() => _ClubLogScreenState();
}

class _ClubLogScreenState extends State<ClubLogScreen> {
  String? _kind; // null = every entry

  static const _order = [
    'match',
    'transfer',
    'offer',
    'development',
    'training',
    'injury',
    'board',
    'manager',
    'standings',
    'cup',
  ];

  String _label(String kind) => switch (kind) {
        'match' => S.t('مباريات', 'Matches'),
        'transfer' => S.t('انتقالات', 'Transfers'),
        'development' => S.t('تطوير', 'Development'),
        'board' => S.t('البورد', 'Board'),
        'cup' => S.t('الكأس', 'Cup'),
        'offer' => S.t('عروض', 'Offers'),
        'manager' => S.t('الإدارة', 'Management'),
        'training' => S.t('تدريب', 'Training'),
        'injury' => S.t('إصابات', 'Injuries'),
        'standings' => S.t('الترتيب', 'Table'),
        _ => kind,
      };

  IconData _icon(String kind) => switch (kind) {
        'match' => Icons.sports_soccer,
        'transfer' => Icons.swap_horiz,
        'development' => Icons.trending_up,
        'board' => Icons.assignment_outlined,
        'cup' => Icons.emoji_events_outlined,
        'offer' => Icons.handshake_outlined,
        'manager' => Icons.badge_outlined,
        'training' => Icons.fitness_center,
        'injury' => Icons.healing_outlined,
        'standings' => Icons.leaderboard_outlined,
        _ => Icons.circle_outlined,
      };

  Color _tone(String kind) => switch (kind) {
        'match' => C.green,
        'transfer' => C.accentSoft,
        'development' => C.warning,
        'board' => C.muted,
        'cup' => C.badgeText,
        'offer' => C.accentSoft,
        'manager' => C.badgeText,
        'training' => C.warning,
        'injury' => const Color(0xFFF0A6A6),
        'standings' => C.green,
        _ => C.muted,
      };

  /// A stored day key (2026-12-22) as a short date.
  String _day(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return key;
    final d = int.tryParse(parts[2]);
    final m = int.tryParse(parts[1]);
    if (d == null || m == null) return key;
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    if (m < 1 || m > 12) return key;
    return S.t('$d ${months[m - 1]}', '$d/${parts[1]}');
  }

  String _count(int n) {
    if (n == 0) return S.t('مفيش أحداث', 'No entries');
    if (n == 1) return S.t('حدث واحد', '1 entry');
    if (n == 2) return S.t('حدثين', '2 entries');
    if (n <= 10) return S.t('$n أحداث', '$n entries');
    return S.t('$n حدث', '$n entries');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    return PageShell(
      current: 'club',
      title: S.t('سجل النادي', 'Club log'),
      subtitle: _count(s.clubEvents.length),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final all = s.clubEvents;
          final rows = _kind == null
              ? all
              : all.where((e) => e.kind == _kind).toList();

          if (all.isEmpty) {
            return Center(
              child: Text(S.t('مفيش أحداث في سجل النادي', 'No club entries yet'),
                  style:
                      ts(size: 15, weight: FontWeight.w600, color: C.muted)),
            );
          }

          // group by season then day, keeping the stored order (newest first)
          final groups = <String, List<ClubEvent>>{};
          for (final e in rows) {
            final key = '${e.season}|${e.day}';
            groups.putIfAbsent(key, () => []).add(e);
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip(S.t('\u0627\u0644\u0643\u0644', 'All'), _kind == null,
                          () => setState(() => _kind = null)),
                      for (final k in _order) ...[
                        const SizedBox(width: 6),
                        _chip(_label(k), _kind == k,
                            () => setState(() => _kind = k)),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: CardBox(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        for (final entry in groups.entries)
                          _group(entry.key, entry.value, ar),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: CardBox(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      for (final k in _order)
                        Expanded(child: _stat(k, all.where((e) => e.kind == k).length)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String kind, int n) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_icon(kind), size: 13, color: _tone(kind)),
              const SizedBox(width: 5),
              Text('$n',
                  style: ts(
                      size: 16, weight: FontWeight.w800, color: C.cream)),
            ],
          ),
          const SizedBox(height: 3),
          Text(_label(kind),
              maxLines: 1,
              style: ts(size: 12, weight: FontWeight.w600, color: C.muted)),
        ],
      );

  Widget _chip(String label, bool on, VoidCallback onTap) => Material(
        color: on ? C.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: on ? C.accent : C.line),
            ),
            child: Text(label,
                maxLines: 1,
                style: ts(
                    size: 14,
                    weight: on ? FontWeight.w700 : FontWeight.w500,
                    color: on ? C.accentSoft : C.muted)),
          ),
        ),
      );

  Widget _group(String key, List<ClubEvent> events, bool ar) {
    final parts = key.split('|');
    final season = int.tryParse(parts.first) ?? 0;
    final day = parts.length > 1 ? parts[1] : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(_day(day),
                  style: ts(size: 15, weight: FontWeight.w800, color: C.cream)),
              const Spacer(),
              Text(S.t('موسم $season', 'Season $season'),
                  style: ts(
                      size: 12, weight: FontWeight.w600, color: C.faint)),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < events.length; i++) ...[
            if (i > 0) const Divider(height: 10, color: Color(0x22EFE7DA)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _tone(events[i].kind).withValues(alpha: 0.16),
                    border: Border.all(
                        color: _tone(events[i].kind).withValues(alpha: 0.5)),
                  ),
                  child: Icon(_icon(events[i].kind),
                      size: 14, color: _tone(events[i].kind)),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(ar ? events[i].ar : events[i].en,
                      style: ts(
                          size: 14, weight: FontWeight.w500, color: C.cream)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
