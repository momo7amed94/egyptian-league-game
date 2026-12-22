import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// This club's own transfers: every buy and sale the game recorded for it,
/// newest first, grouped by day. The rows are the stored club events — the
/// screen reads them and adds nothing.
class MyTransfersScreen extends StatelessWidget {
  const MyTransfersScreen({super.key});

  static List<ClubEvent> _rows(AppState s) =>
      s.clubEvents.where((e) => e.kind == 'transfer').toList();

  static bool _buy(ClubEvent e) => e.ar.startsWith('شراء') || e.en.startsWith('Buy');
  static bool _sell(ClubEvent e) =>
      e.ar.startsWith('بيع') || e.en.startsWith('Sell') || e.en.startsWith('Sold');

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => PageShell(
      current: 'mytransfers',
      title: S.t('انتقالاتي', 'My transfers'),
      subtitle: _count(_rows(s).length),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final rows = _rows(s);
          final buys = rows.where(_buy).length;
          final sells = rows.where(_sell).length;

          final groups = <String, List<ClubEvent>>{};
          for (final e in rows) {
            groups.putIfAbsent('${e.season}|${e.day}', () => []).add(e);
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: _stat(
                        Icons.south_west,
                        '$buys',
                        S.t('شراء', 'Bought'),
                        C.green,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _stat(
                        Icons.north_east,
                        '$sells',
                        S.t('بيع', 'Sold'),
                        C.accentSoft,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _stat(
                        Icons.swap_horiz,
                        '${rows.length}',
                        S.t('إجمالي الانتقالات', 'All transfers'),
                        C.accentSoft,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  children: [
                    CardBox(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      child: rows.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.swap_horiz,
                                        size: 30, color: C.faint),
                                    const SizedBox(height: 6),
                                    Text(
                                      S.t('مفيش انتقالات لسه',
                                          'No transfers yet'),
                                      style: ts(
                                          size: 15,
                                          weight: FontWeight.w700,
                                          color: C.muted),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final g in groups.entries) ...[
                                  Padding(
                                    padding:
                                        const EdgeInsets.only(top: 4, bottom: 2),
                                    child: Row(
                                      children: [
                                        Text(_day(g.key.split('|').last),
                                            style: ts(
                                                size: 12,
                                                weight: FontWeight.w700,
                                                color: C.faint)),
                                        const Spacer(),
                                        Text(
                                            S.t(
                                                'موسم ${g.key.split('|').first}',
                                                'Season ${g.key.split('|').first}'),
                                            style: ts(
                                                size: 12,
                                                weight: FontWeight.w600,
                                                color: C.faint)),
                                      ],
                                    ),
                                  ),
                                  for (var i = 0; i < g.value.length; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                          height: 8, color: Color(0x22EFE7DA)),
                                    _row(g.value[i], ar),
                                  ],
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }

  String _count(int n) {
    if (n == 0) return S.t('مفيش انتقالات', 'No transfers');
    if (n == 1) return S.t('انتقال واحد', '1 transfer');
    if (n == 2) return S.t('انتقالين', '2 transfers');
    if (n <= 10) return S.t('$n انتقالات', '$n transfers');
    return S.t('$n انتقال', '$n transfers');
  }

  String _day(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return key;
    final d = int.tryParse(parts[2]);
    final m = int.tryParse(parts[1]);
    if (d == null || m == null || m < 1 || m > 12) return key;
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
    return S.t('$d ${months[m - 1]}', '$d/${parts[1]}');
  }

  Widget _stat(IconData icon, String value, String label, Color tone) =>
      CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tone.withValues(alpha: 0.14),
                border: Border.all(color: tone.withValues(alpha: 0.45)),
              ),
              child: Icon(icon, size: 15, color: tone),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value,
                      maxLines: 1,
                      style: ts(
                          size: 16, weight: FontWeight.w800, color: C.cream)),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                          size: 12, weight: FontWeight.w600, color: C.muted)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _row(ClubEvent e, bool ar) {
    final buy = _buy(e);
    final sell = _sell(e);
    final tone = buy ? C.green : (sell ? C.accentSoft : C.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tone.withValues(alpha: 0.16),
              border: Border.all(color: tone.withValues(alpha: 0.5)),
            ),
            child: Icon(buy ? Icons.south_west : Icons.north_east,
                size: 14, color: tone),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(ar ? e.ar : e.en,
                style: ts(size: 14, weight: FontWeight.w500, color: C.cream)),
          ),
        ],
      ),
    );
  }
}
