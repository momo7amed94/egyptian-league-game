import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/news.dart';
import '../../widgets/common.dart';

/// 34 — the league paper.
///
/// Every line comes from [AppState.leagueNews], which is built by
/// `leagueNewsFrom` out of numbers the season already produced. No line is
/// added to fill the page: if the season has no fact behind it, it is not
/// written.
class LeagueNewsScreen extends StatelessWidget {
  const LeagueNewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final items = s.leagueNews;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('الجورنال', 'The paper'),
                subtitle: S.t('كل سطر وراه رقم من الموسم',
                    'Every line has a season number behind it'),
              ),
              Expanded(
                child: items.isEmpty
                    ? _empty()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _item(s, items[i], ar),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty() => Center(
        child: Text(
          S.t('لسه مفيش أخبار', 'No news yet'),
          style: ts(size: 17, weight: FontWeight.w600, color: C.muted),
        ),
      );

  Widget _item(AppState s, NewsItem n, bool ar) {
    final title = ar ? n.titleAr : n.titleEn;
    final body = ar ? n.bodyAr : n.bodyEn;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _tag(n.kind, ar),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: ts(size: 17, weight: FontWeight.w700, height: 1.3),
                    children: _spans(s, title, ar),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              style: ts(
                  size: 15, weight: FontWeight.w400, color: C.muted, height: 1.5),
              children: _spans(s, body, ar),
            ),
          ),
        ],
      ),
    );
  }

  /// A small label for the kind of the line, so the page reads as sections.
  Widget _tag(String kind, bool ar) {
    final (label, tone) = switch (kind) {
      'round' => (S.t('الجولة', 'Round'), const Color(0xFFB071E8)),
      'table' => (S.t('الجدول', 'Table'), const Color(0xFFF2C230)),
      'scorers' => (S.t('هدافين', 'Scorers'), const Color(0xFF3FBF7F)),
      'assists' => (S.t('تمريرات', 'Assists'), const Color(0xFF6FB3F2)),
      'run' => (S.t('سلسلة', 'Run'), const Color(0xFFE07A5F)),
      'transfer' => (S.t('انتقالات', 'Transfers'), const Color(0xFFB071E8)),
      'cup' => (S.t('الكأس', 'Cup'), const Color(0xFFF2C230)),
      _ => (S.t('خبر', 'News'), const Color(0xFFB071E8)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      child: Text(label,
          style: ts(size: 11, weight: FontWeight.w700, color: tone)),
    );
  }

  /// The text with each club's crest sitting in front of its name, because a
  /// club name never appears in this game without its crest.
  List<InlineSpan> _spans(AppState s, String text, bool ar) {
    final byName = <String, Club>{};
    for (final c in s.clubs) {
      final name = ar ? c.ar : c.en;
      if (name.isNotEmpty) byName[name] = c;
    }
    final keys = byName.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final spans = <InlineSpan>[];
    final buf = StringBuffer();
    var i = 0;
    while (i < text.length) {
      String? hit;
      for (final k in keys) {
        if (text.startsWith(k, i)) {
          hit = k;
          break;
        }
      }
      if (hit == null) {
        buf.write(text[i]);
        i++;
        continue;
      }
      if (buf.isNotEmpty) {
        spans.add(TextSpan(text: buf.toString()));
        buf.clear();
      }
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: ClubBadge(club: byName[hit], size: 15),
        ),
      ));
      spans.add(TextSpan(text: hit));
      i += hit.length;
    }
    if (buf.isNotEmpty) spans.add(TextSpan(text: buf.toString()));
    return spans;
  }
}
