import 'package:egyptleague/data/positions.dart';
import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/formations.dart';
import '../../widgets/common.dart';

/// Seven stat pages for one finished match: goals, shots, ratings, possession,
/// formation, pitch zones and cards. Every number comes from the stored
/// MatchResult; a page with no data says so instead of drawing a placeholder.
class MatchStatsScreen extends StatefulWidget {
  final Fixture? fixture;
  const MatchStatsScreen({super.key, this.fixture});

  @override
  State<MatchStatsScreen> createState() => _MatchStatsScreenState();
}

class _MatchStatsScreenState extends State<MatchStatsScreen> {
  // `page` lets the screen inventory open a given page directly.
  int _page =
      int.tryParse(Uri.base.queryParameters['page'] ?? '')?.clamp(0, 6) ?? 0;

  Fixture? _pick(AppState s) {
    if (widget.fixture != null) return widget.fixture;
    final played = s.schedule.where((f) => s.results.containsKey(f.id)).toList();
    if (played.isEmpty) return null;
    final mine = played.where((f) =>
        s.club != null && (f.homeId == s.club!.id || f.awayId == s.club!.id));
    final pool = mine.isNotEmpty ? mine.toList() : played;
    return pool.last;
  }

  List<String> _tabs(bool ar) => [
        S.t('الأهداف', 'Goals'),
        S.t('التسديدات', 'Shots'),
        S.t('التقييمات', 'Ratings'),
        S.t('الاستحواذ', 'Possession'),
        S.t('التشكيل', 'Formation'),
        S.t('مناطق الملعب', 'Pitch zones'),
        S.t('الكروت', 'Cards'),
      ];

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final f = _pick(s);
    final r = f == null ? null : s.resultFor(f);
    final home = f == null ? null : s.clubById(f.homeId);
    final away = f == null ? null : s.clubById(f.awayId);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ScrollAway(
            header: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _header(s, f),
                if (r != null && f != null) _tabsRow(ar),
              ],
            ),
            body: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: (r == null || f == null)
                      ? Center(
                          child: Text(
                              S.t('مفيش إحصاءات لماتش خلص',
                                  'No stats for a finished match yet'),
                              style: ts(
                                  size: 15,
                                  weight: FontWeight.w600,
                                  color: C.muted)),
                        )
                      : PageView(
                          controller: PageController(initialPage: _page),
                          onPageChanged: (i) => setState(() => _page = i),
                          children: [
                            _goalsPage(s, r, home, away, ar),
                            _shotsPage(s, r, home, away, ar),
                            _ratingsPage(s, r, home, away, ar),
                            _possessionPage(s, r, home, away, ar),
                            _formationPage(s, r, home, away, ar),
                            _zonesPage(s, r, home, away, ar),
                            _cardsPage(s, r, home, away, ar),
                          ],
                        ),
                ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(AppState s, Fixture? f) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF241338), Color(0xFF1A1030)],
        ),
        border: Border(bottom: BorderSide(color: C.cardBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: C.warning.withValues(alpha: 0.16),
              border: Border.all(color: C.warning.withValues(alpha: 0.7)),
            ),
            child: const Icon(Icons.bar_chart, size: 15, color: C.warning),
          ),
          const SizedBox(width: 10),
          Text(S.t('إحصاءات الماتش', 'Match stats'),
              style: ts(size: 17, weight: FontWeight.w800, color: C.cream)),
          const Spacer(),
          if (f != null)
            Text(S.t('الجولة ${f.round}', 'Round ${f.round}'),
                style: ts(size: 15, weight: FontWeight.w700, color: C.muted)),
        ],
      ),
    );
  }

  Widget _tabsRow(bool ar) {
    final tabs = _tabs(ar);
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final on = i == _page;
          return GestureDetector(
            onTap: () => setState(() => _page = i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? C.accent : const Color(0x33EFE7DA),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                    color: on ? C.accentSoft : const Color(0x33EFE7DA)),
              ),
              child: Text(tabs[i],
                  style: ts(
                      size: 15,
                      weight: FontWeight.w800,
                      color: on ? C.cream : C.muted)),
            ),
          );
        },
      ),
    );
  }

  // ----------------------------------------------------------- shared bits

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xCC1A1226),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF433F44)),
        ),
        child: child,
      );

  Widget _empty(String ar, String en) => _card(
        child: Center(
          child: Text(S.t(ar, en),
              style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
        ),
      );

  Widget _teamHeader(Club? home, Club? away, bool ar) {
    return Row(
      children: [
        ClubBadge(club: home, size: 26),
        const SizedBox(width: 6),
        Expanded(
          child: Text(home?.name(ar) ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 15, weight: FontWeight.w700, color: C.cream)),
        ),
        Expanded(
          child: Text(away?.name(ar) ?? '',
              maxLines: 1,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 15, weight: FontWeight.w700, color: C.cream)),
        ),
        const SizedBox(width: 6),
        ClubBadge(club: away, size: 26),
      ],
    );
  }

  /// A two-sided bar: home fills from the start, away from the end.
  Widget _duoBar(int h, int a, Color home, Color away, {double height = 12}) {
    final total = h + a;
    final hf = total == 0 ? 0.5 : h / total;
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            flex: (hf * 1000).round().clamp(1, 999),
            child: Container(
              decoration: BoxDecoration(
                color: home,
                borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(6)),
              ),
            ),
          ),
          const SizedBox(width: 2),
          Expanded(
            flex: ((1 - hf) * 1000).round().clamp(1, 999),
            child: Container(
              decoration: BoxDecoration(
                color: away,
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(6)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPair(String label, int h, int a, {String? unit}) {
    final st = numStyle(size: 15, weight: FontWeight.w900, color: C.cream);
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$h${unit ?? ''}', style: st),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text('-', style: st),
              ),
              Text('$a${unit ?? ''}', style: st),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, int h, int a,
      {String? unit, double barHeight = 12, double gap = 4}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            children: [
              Text('$h${unit ?? ''}',
                  style: numStyle(
                      size: 15, weight: FontWeight.w900, color: C.cream)),
              Expanded(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: ts(
                        size: 15, weight: FontWeight.w600, color: C.muted)),
              ),
              Text('$a${unit ?? ''}',
                  style: numStyle(
                      size: 15, weight: FontWeight.w900, color: C.cream)),
            ],
          ),
          SizedBox(height: gap),
          _duoBar(h, a, const Color(0xFFF2C230), const Color(0xFFB071E8),
              height: barHeight),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- pages

  Widget _goalsPage(
      AppState s, MatchResult r, Club? home, Club? away, bool ar) {
    final goals = r.events.where((e) => e.type == 'goal').toList();
    final homeGoals = goals.where((e) => e.clubId == home?.id).toList();
    final awayGoals = goals.where((e) => e.clubId != home?.id).toList();

    Widget row(MatchEvent e, Color tone) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: C.green.withValues(alpha: 0.16),
                border: Border.all(color: C.green.withValues(alpha: 0.55)),
              ),
              child: Text("${e.minute}'",
                  style: numStyle(
                      size: 9, weight: FontWeight.w900, color: C.green)),
            ),
            const SizedBox(width: 6),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(shape: BoxShape.circle, color: tone),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(ar ? e.textAr : e.textEn,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w600, color: C.cream)),
            ),
          ],
        ),
      );
    }

    Widget column(Club? club, List<MatchEvent> list, Color tone,
        {bool fill = false}) {
      return Container(
        padding: const EdgeInsets.fromLTRB(9, 8, 9, 6),
        decoration: BoxDecoration(
          color: const Color(0xCC1A1226),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF433F44)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClubBadge(club: club, size: 22),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(club?.name(ar) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          ts(size: 15, weight: FontWeight.w800, color: C.cream)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: tone.withValues(alpha: 0.6)),
                  ),
                  child: Text('${list.length}',
                      style: numStyle(
                          size: 15, weight: FontWeight.w900, color: tone)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            list.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Center(
                      child: Text(S.t('مفيش أهداف', 'No goals'),
                          style: ts(
                              size: 15,
                              weight: FontWeight.w600,
                              color: C.muted)),
                    ),
                  )
                : fill
                    ? Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [for (final e in list) row(e, tone)],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [for (final e in list) row(e, tone)],
                      ),
          ],
        ),
      );
    }

    return Column(
      children: [
        _teamHeader(home, away, ar),
        const SizedBox(height: 8),
        if (goals.isEmpty)
          Expanded(child: _empty('ماتش من غير أهداف', 'A match without goals'))
        else if (MediaQuery.of(context).size.height >= 500) ...[
          Expanded(
            flex: 2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                    child: column(home, homeGoals, const Color(0xFFF2C230),
                        fill: true)),
                const SizedBox(width: 8),
                Expanded(
                    child: column(away, awayGoals, const Color(0xFFB071E8),
                        fill: true)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const SizedBox(height: 10),
          Expanded(
            flex: 3,
            child: _card(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statRow(S.t('تسديدات', 'Shots'), r.homeShots, r.awayShots,
                      barHeight: 24, gap: 10),
                  _statRow(S.t('على المرمى', 'On target'), r.homeOnTarget,
                      r.awayOnTarget,
                      barHeight: 24, gap: 10),
                  _statRow(S.t('ركنيات', 'Corners'), r.homeCorners,
                      r.awayCorners,
                      barHeight: 24, gap: 10),
                  _statRow(S.t('استحواذ', 'Possession'), r.homePossession,
                      100 - r.homePossession,
                      unit: '%', barHeight: 24, gap: 10),
                ],
              ),
            ),
          ),
        ] else
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                    child: column(home, homeGoals, const Color(0xFFF2C230))),
                const SizedBox(width: 8),
                Expanded(
                    child: column(away, awayGoals, const Color(0xFFB071E8))),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Builder(builder: (context) {
            if (MediaQuery.of(context).size.height < 500) {
              return _card(
                child: Row(
                  children: [
                    _miniPair(S.t('تسديدات', 'Shots'), r.homeShots,
                        r.awayShots),
                    _miniPair(S.t('على المرمى', 'On target'), r.homeOnTarget,
                        r.awayOnTarget),
                    _miniPair(S.t('استحواذ', 'Possession'), r.homePossession,
                        100 - r.homePossession,
                        unit: '%'),
                  ],
                ),
              );
            }
            return _card(
              child: Column(
                children: [
                  _statRow(S.t('تسديدات', 'Shots'), r.homeShots, r.awayShots),
                  _statRow(S.t('على المرمى', 'On target'), r.homeOnTarget,
                      r.awayOnTarget),
                  _statRow(S.t('استحواذ', 'Possession'), r.homePossession,
                      100 - r.homePossession,
                      unit: '%'),
                ],
              ),
            );
          }),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _shotsPage(
      AppState s, MatchResult r, Club? home, Club? away, bool ar) {
    return Column(
      children: [
        _teamHeader(home, away, ar),
        const SizedBox(height: 8),
        Expanded(
          child: _card(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _statRow(S.t('تسديدات', 'Shots'), r.homeShots, r.awayShots),
                _statRow(S.t('على المرمى', 'On target'), r.homeOnTarget,
                    r.awayOnTarget),
                _statRow(S.t('ركنيات', 'Corners'), r.homeCorners, r.awayCorners),
                _statRow(
                    S.t('تسديد خارج', 'Off target'),
                    (r.homeShots - r.homeOnTarget).clamp(0, 99),
                    (r.awayShots - r.awayOnTarget).clamp(0, 99)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _ratingsPage(
      AppState s, MatchResult r, Club? home, Club? away, bool ar) {
    final entries = r.ratings.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    Player? find(String id) {
      for (final c in [home, away]) {
        if (c == null) continue;
        for (final p in c.players) {
          if (p.id == id) return p;
        }
      }
      return null;
    }

    return Column(
      children: [
        _teamHeader(home, away, ar),
        const SizedBox(height: 8),
        Expanded(
          child: entries.isEmpty
              ? _empty(
                  'مفيش تقييمات للماتش ده', 'No ratings for this match')
              : _card(
                  child: ListView.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, i) {
                      final e = entries[i];
                      final p = find(e.key);
                      final tone = e.value >= 7.5
                          ? C.green
                          : (e.value >= 6.0 ? C.warning : C.red);
                      return Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tone.withValues(alpha: 0.16),
                              border: Border.all(color: tone.withValues(alpha: 0.6)),
                            ),
                            child: Text(e.value.toStringAsFixed(1),
                                style: numStyle(
                                    size: 9, weight: FontWeight.w900, color: tone)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                                p == null ? e.key : (ar ? p.ar : p.en),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: C.cream)),
                          ),
                          if (p != null)
                            Text(ar ? posNameAr(p.posAr, p.pos) : p.pos,
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: C.muted)),
                        ],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _possessionPage(
      AppState s, MatchResult r, Club? home, Club? away, bool ar) {
    final h = r.homePossession;
    final a = 100 - h;
    return Column(
      children: [
        _teamHeader(home, away, ar),
        const SizedBox(height: 8),
        Expanded(
          child: _card(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(S.t('الاستحواذ', 'Possession'),
                    style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$h%',
                        style: numStyle(
                            size: 30, weight: FontWeight.w900, color: C.cream)),
                    Text('$a%',
                        style: numStyle(
                            size: 30, weight: FontWeight.w900, color: C.cream)),
                  ],
                ),
                const SizedBox(height: 10),
                _duoBar(h, a, const Color(0xFFF2C230), const Color(0xFFB071E8)),
                const SizedBox(height: 16),
                _statRow(S.t('تسديدات', 'Shots'), r.homeShots, r.awayShots),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _formationPage(
      AppState s, MatchResult r, Club? home, Club? away, bool ar) {
    const standard = '4-3-3';

    Widget token(String label, bool filled, double d) {
      return Container(
        width: d,
        height: d,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? const Color(0xFFF2C230) : const Color(0x55EFE7DA),
          border: Border.all(color: const Color(0xCC12101A), width: 1.1),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(label,
                style: numStyle(
                    size: d * 0.36,
                    weight: FontWeight.w900,
                    color: const Color(0xFF12101A))),
          ),
        ),
      );
    }

    Widget pitch(Club? club, String code, Map<String, String>? lineup) {
      final slots = formationFor(code).slots;
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ClubBadge(club: club, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(club?.name(ar) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          ts(size: 15, weight: FontWeight.w800, color: C.cream)),
                ),
                Text(code,
                    style:
                        numStyle(size: 15, weight: FontWeight.w800, color: C.gold)),
              ],
            ),
            const SizedBox(height: 5),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                final d = (box.maxWidth * 0.055).clamp(22.0, 38.0);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF1C6E36), Color(0xFF2C8F49)],
                          ),
                        ),
                      ),
                    ),
                    for (var i = 0; i < slots.length; i++)
                      Positioned(
                        left: slots[i].x * box.maxWidth - d / 2,
                        top: (1 - slots[i].y) * box.maxHeight - d / 2,
                        child: token(
                          slots[i].labelEn,
                          lineup != null && lineup[slots[i].key] != null,
                          d,
                        ),
                      ),
                  ],
                );
              }),
            ),

          ],
        ),
      );
    }

    return Column(
      children: [
        _teamHeader(home, away, ar),
        const SizedBox(height: 8),
        Expanded(
          child: _card(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                pitch(s.club, s.formationCode, s.lineup),
                const SizedBox(width: 10),
                pitch(
                    s.club != null && home != null && s.club!.id == home.id
                        ? away
                        : home,
                    standard,
                    null),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _zonesPage(
      AppState s, MatchResult r, Club? home, Club? away, bool ar) {
    final labels = [
      S.t('دفاع', 'Def'),
      S.t('وسط', 'Mid'),
      S.t('هجوم', 'Att'),
    ];
    final hz = r.homeZones;
    final az = r.awayZones;
    final homeMid = hz.length > 1 ? hz[1] : 0;
    final awayMid = az.length > 1 ? az[1] : 0;
    final midLeads =
        homeMid == awayMid ? null : (homeMid > awayMid ? home : away);
    final midHigh = homeMid >= awayMid ? homeMid : awayMid;
    final midLow = homeMid >= awayMid ? awayMid : homeMid;
    const gold = Color(0xFFF2C230);
    const purple = Color(0xFFB071E8);

    Widget summary() => midLeads != null
        ? Row(
            children: [
              ClubBadge(club: midLeads, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  S.t(
                    '${midLeads.name(ar)} بيسيطر على الوسط · \u2066$midHigh%\u2069 مقابل \u2066$midLow%\u2069',
                    '${midLeads.name(false)} controls midfield · \u2066$midHigh%\u2069 to \u2066$midLow%\u2069',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w700, color: C.cream),
                ),
              ),
            ],
          )
        : Text(
            S.t('الوسط متقاسم بين الفريقين', 'Midfield is split between the two'),
            style: ts(size: 15, weight: FontWeight.w700, color: C.cream),
          );

    // Compact: two short zone rows under the one-line summary.
    Widget zoneBar(String title, List<int> zones, Color tone, {Club? club}) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (club != null) ...[
                ClubBadge(club: club, size: 16),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        ts(size: 15, weight: FontWeight.w700, color: C.muted)),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              for (var i = 0; i < zones.length; i++) ...[
                Expanded(
                  flex: zones[i].clamp(1, 100),
                  child: Container(
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: tone.withValues(alpha: 0.25 + i * 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('${labels[i]} ${zones[i]}%',
                        style: ts(
                            size: 15, weight: FontWeight.w700, color: C.cream)),
                  ),
                ),
                if (i < zones.length - 1) const SizedBox(width: 3),
              ],
            ],
          ),
        ],
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _teamHeader(home, away, ar),
              const SizedBox(height: 8),
              _card(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    summary(),
                    const SizedBox(height: 14),
                    zoneBar(home?.name(ar) ?? '', hz, gold, club: home),
                    const SizedBox(height: 12),
                    zoneBar(away?.name(ar) ?? '', az, purple, club: away),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardsPage(
      AppState s, MatchResult r, Club? home, Club? away, bool ar) {
    final cards = r.events.where((e) => e.type == 'card').toList();
    return Column(
      children: [
        _teamHeader(home, away, ar),
        const SizedBox(height: 8),
        Expanded(
          child: cards.isEmpty
              ? _empty('مفيش كروت في الماتش ده', 'No cards in this match')
              : _card(
                  child: ListView.separated(
                    itemCount: cards.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, i) {
                      final e = cards[i];
                      return Row(
                        children: [
                          Container(
                            width: 16,
                            height: 22,
                            decoration: BoxDecoration(
                              color: C.red,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text("${e.minute}'",
                              style: numStyle(
                                  size: 15,
                                  weight: FontWeight.w800,
                                  color: C.red)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(ar ? e.textAr : e.textEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: C.cream)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
