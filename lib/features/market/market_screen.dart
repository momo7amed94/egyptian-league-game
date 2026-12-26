import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/responsive.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../extra/more_screens.dart';
import 'scout_screen.dart';
import '../team/player_sheet.dart';
import '../team/player_screen.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});
  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  String _g = 'ALL';
  String _sort = 'rating';
  String _q = '';
  int _minRating = 0;
  int _maxValue = 0; // in millions, 0 = no cap
  int _maxAge = 0; // 0 = no cap

  int get _activeFilters =>
      (_minRating > 0 ? 1 : 0) + (_maxValue > 0 ? 1 : 0) + (_maxAge > 0 ? 1 : 0);

  List<MapEntry<Player, Club>> _rows() {
    final s = AppState.I;
    final out = <MapEntry<Player, Club>>[];
    for (final c in s.clubs) {
      for (final p in c.players) {
        if (_g != 'ALL' && p.grp != _g) continue;
        if (_q.isNotEmpty && !p.ar.contains(_q) && !p.en.toLowerCase().contains(_q.toLowerCase())) {
          continue;
        }
        if (_minRating > 0 && (p.rating ?? 0) < _minRating) continue;
        if (_maxValue > 0 && (p.value ?? 0) > _maxValue) continue;
        if (_maxAge > 0 && (p.age ?? 99) > _maxAge) continue;
        out.add(MapEntry(p, c));
      }
    }
    if (_sort == 'rating') {
      out.sort((a, b) => (b.key.rating ?? 0).compareTo(a.key.rating ?? 0));
    } else if (_sort == 'value') {
      out.sort((a, b) => (b.key.value ?? 0).compareTo(a.key.value ?? 0));
    } else if (_sort == 'age') {
      out.sort((a, b) => (a.key.age ?? 99).compareTo(b.key.age ?? 99));
    } else if (_sort == 'name') {
      out.sort((a, b) => (a.key.ar).compareTo(b.key.ar));
    } else {
      out.sort((a, b) => (a.key.rating ?? 0).compareTo(b.key.rating ?? 0));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const _NoClub();
    final rows = _rows();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  children: [
                    GoldChip(
                      label: S.t(
                        '${arPlayer(rows.length)}',
                        '${rows.length} players',
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ScoutScreen()),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: C.surface2,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: C.line),
                        ),
                        child: Text(S.t('سكاوت', 'Scout'),
                            style: ts(size: 15, weight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(behavior: HitTestBehavior.opaque, 
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TransfersScreen()),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: C.surface2,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: C.line),
                        ),
                        child: Text(S.t('انتقالات', 'Transfers'),
                            style: ts(size: 15, weight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
              ScreenHeader(
                title: S.t('السوق', 'Market'),
                subtitle: S.t('كل لاعيبة الدوري · أسعار وتقييمات', 'Every league player · prices and ratings'),
                showBack: false,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v),
                  style: ts(size: 16, weight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: S.t('دور على لاعب...', 'Search a player...'),
                    hintStyle: ts(size: 16, weight: FontWeight.w400, color: C.muted),
                    prefixIcon: const Icon(Icons.search, color: C.muted, size: 20),
                    filled: true,
                    fillColor: C.surface.withValues(alpha: 0.9),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: C.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: C.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: C.accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: Stack(
                  children: [
                    ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: _filterChip(context),
                        ),
                        _chip('ALL', S.t('الكل', 'All')),
                        _chip('GK', S.t('حراس', 'GK')),
                        _chip('DEF', S.t('دفاع', 'DEF')),
                        _chip('MID', S.t('وسط', 'MID')),
                        _chip('FWD', S.t('هجوم', 'FWD')),
                        const SizedBox(width: 6),
                        _chipSort('rating', S.t('تقييم', 'Rating')),
                        _chipSort('value', S.t('سعر', 'Price')),
                        _chipSort('age', S.t('سن', 'Age')),
                        _chipSort('name', S.t('اسم', 'Name')),
                        const SizedBox(width: 12),
                      ],
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 24,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [C.bg, C.bg.withValues(alpha: 0)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                  child: Text(
                    S.t(
                        'مفيش لاعب مطابق للفلاتر دي — شيل فلتر وجرّب تاني.',
                        'No player matches these filters — clear one and try again.'),
                    textAlign: TextAlign.center,
                    style: ts(size: 15, weight: FontWeight.w600, color: C.muted),
                  ),
                )
              else ...[
                ...rows.map((r) => _row(context, r)),
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String key, String label) {
    final active = _g == key;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Material(
        color: active ? C.accent.withValues(alpha: 0.16) : C.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => setState(() => _g = key),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: active ? C.accent : C.line),
            ),
            child: Text(label,
                style: ts(
                    size: 15,
                    weight: active ? FontWeight.w700 : FontWeight.w400,
                    color: active ? C.accentSoft : C.muted)),
          ),
        ),
      ),
    );
  }

  Widget _chipSort(String key, String label) {
    final active = _sort == key;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Material(
        color: active ? C.surface2 : C.surface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () => setState(() => _sort = key),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: active ? C.accentDeep : C.line),
            ),
            child: Row(
              children: [
                Icon(Icons.swap_vert, size: 16, color: active ? C.accent : C.muted),
                const SizedBox(width: 4),
                Text(label,
                    style: ts(
                        size: 15,
                        weight: active ? FontWeight.w700 : FontWeight.w400,
                        color: active ? C.accentSoft : C.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterChip(BuildContext context) {
    final on = _activeFilters > 0;
    return Material(
      color: on ? C.accent.withValues(alpha: 0.16) : C.surface.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () => _openFilters(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: on ? C.accentDeep : C.line),
          ),
          child: Row(
            children: [
              Icon(Icons.tune, size: 16, color: on ? C.accent : C.muted),
              const SizedBox(width: 4),
              Text(
                on
                    ? S.t('فلاتر ($_activeFilters)', 'Filters ($_activeFilters)')
                    : S.t('فلاتر', 'Filters'),
                style: ts(
                  size: 15,
                  weight: on ? FontWeight.w700 : FontWeight.w400,
                  color: on ? C.accentSoft : C.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFilters(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: R.sheetMaxHeight(context),
        maxWidth: R.sheetMaxWidth(context),
      ),
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Widget group(String title, List<(String, int)> opts, int cur, void Function(int) set) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Text(title, style: ts(size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final o in opts)
                      Material(
                        color: cur == o.$2
                            ? C.accent.withValues(alpha: 0.2)
                            : C.surface2,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            set(o.$2);
                            setSheet(() {});
                            setState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: cur == o.$2 ? C.accent : C.line,
                              ),
                            ),
                            child: Text(
                              o.$1,
                              style: ts(
                                size: 15,
                                weight: cur == o.$2
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: cur == o.$2 ? C.accentSoft : C.cream,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: C.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(S.t('فلاتر السوق', 'Market filters'),
                      style: ts(size: 19, weight: FontWeight.w700)),
                  group(S.t('أقل تقييم', 'Minimum rating'),
                      [(S.t('الكل', 'Any'), 0), ('70+', 70), ('75+', 75), ('80+', 80)],
                      _minRating, (v) => _minRating = v),
                  group(S.t('أقصى سعر', 'Maximum price'),
                      [
                        (S.t('الكل', 'Any'), 0),
                        ('≤ 5M', 5),
                        ('≤ 10M', 10),
                        ('≤ 20M', 20),
                        ('≤ 40M', 40),
                      ],
                      _maxValue, (v) => _maxValue = v),
                  group(S.t('أقصى سن', 'Maximum age'),
                      [(S.t('الكل', 'Any'), 0), ('≤ 23', 23), ('≤ 27', 27), ('≤ 30', 30)],
                      _maxAge, (v) => _maxAge = v),
                  const SizedBox(height: 14),
                  GoldButton(
                    label: S.t('تم', 'Done'),
                    onTap: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, MapEntry<Player, Club> e) {
    final p = e.key;
    final c = e.value;
    final listing = AppState.I.market
        .where((l) => l.playerId == p.id)
        .cast<Listing?>()
        .firstWhere((l) => true, orElse: () => null);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PlayerScreen(player: p)),
          ),
          onLongPress: () => showPlayerSheet(context, p, c),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                RatingPill(rating: p.rating, size: 42),
                const SizedBox(width: 10),
                PlayerAvatar(player: p, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.ar,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ts(size: 16, weight: FontWeight.w700, height: 1.2)),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          ClubBadge(club: c, size: 16),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${c.name(AppState.I.arabic)} · ${AppState.I.arabic ? p.posAr : p.pos}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 96,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(egpShort(p.value),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: ts(
                              size: 15,
                              weight: FontWeight.w700,
                              color: C.accentSoft)),
                      if (listing != null)
                        Text(
                            S.t('فاضل ${listing.daysLeft} جولات',
                                '${listing.daysLeft} rounds left'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(
                                size: 15,
                                weight: FontWeight.w400,
                                color: C.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the market says when no club is loaded: an empty page would read as a
/// broken screen, so it names the one thing a manager can do about it.
class _NoClub extends StatelessWidget {
  const _NoClub();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              S.t('مفيش نادي محمّل دلوقتي — اقفل اللعبة وافتحها تاني.',
                  'No club is loaded — close the game and open it again.'),
              textAlign: TextAlign.center,
              style: ts(size: 16, weight: FontWeight.w600, color: C.muted),
            ),
          ),
        ),
      ),
    );
  }
}
