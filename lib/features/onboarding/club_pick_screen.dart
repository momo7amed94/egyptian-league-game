import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/responsive.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/season_cloud.dart';
import '../../widgets/common.dart';
import '../../widgets/sheet_frame.dart';

class ClubPickScreen extends StatefulWidget {
  const ClubPickScreen({super.key});
  @override
  State<ClubPickScreen> createState() => _ClubPickScreenState();
}

class _ClubPickScreenState extends State<ClubPickScreen> {
  String _q = '';
  Map<int, String> _taken = const {};

  @override
  void initState() {
    super.initState();
    _loadTaken();
  }

  /// Clubs are exclusive: whoever took one keeps it, and the rest of the list
  /// shows the empty clubs only.
  Future<void> _loadTaken() async {
    if (!AppState.I.firebaseReady) return;
    final taken = await SeasonCloud.I.takenClubs();
    if (!mounted) return;
    setState(() => _taken = taken);
  }

  @override
  int get _cols {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 1100) return 6;
    if (w >= 780) return 5;
    if (w >= 560) return 4;
    return 3;
  }

  Widget build(BuildContext context) {
    final s = AppState.I;
    final clubs = s.clubs
        .where((c) =>
            _q.isEmpty ||
            c.ar.contains(_q) ||
            c.en.toLowerCase().contains(_q.toLowerCase()))
        .toList()
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          // One scroll for the whole page: the title and the search box ride
          // up with the clubs, so the full list is reachable.
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
              ScreenHeader(
                title: S.t('اختر ناديك', 'Pick your club'),
                subtitle: S.t('الدوري المصري الممتاز · 2026/2027', 'Egyptian Premier League · 2026/2027'),
                showBack: false,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    GoldChip(label: '${s.clubs.length} نادي'),
                    const Spacer(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v),
                  style: ts(size: 16, weight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: S.t('دور على ناديك...', 'Search your club...'),
                    hintStyle: ts(size: 16, weight: FontWeight.w400, color: C.muted),
                    prefixIcon: const Icon(Icons.search, color: C.muted, size: 20),
                    filled: true,
                    fillColor: C.surface.withValues(alpha: 0.9),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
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
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                sliver: SliverGrid(
                  // The grid follows the width: a landscape phone gets more
                  // columns instead of three cards taller than the screen.
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _cols,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: _cols >= 5 ? 1.0 : (_cols == 4 ? 0.86 : 0.74),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _clubTile(clubs[i]),
                    childCount: clubs.length,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _clubTile(Club c) {
    final owner = _taken[c.id];
    final taken = owner != null && owner.isNotEmpty;
    return Material(
      color: taken
          ? C.surface.withValues(alpha: 0.5)
          : C.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: ValueKey('club-tile-${c.id}'),
        borderRadius: BorderRadius.circular(18),
        onTap: taken ? null : () => _confirm(c),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: taken ? C.rowDivider : C.line),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Opacity(
                opacity: taken ? 0.35 : 1,
                child: ClubBadge(club: c, size: 42),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  c.name(AppState.I.arabic),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w700, height: 1.2),
                ),
              ),
              if (taken)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(S.t('خدها $owner', 'Taken by $owner'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: C.accentSoft)),
                ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(rating1(c.rating),
                      style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
                  const SizedBox(width: 4),
                  const Icon(Icons.star, size: 13, color: C.accent),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirm(Club c) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      // The body scrolls when the screen is short; the confirm button is
      // pinned below it, so a landscape phone can always reach it.
      builder: (ctx) => SheetFrame(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClubBadge(club: c, size: 72 * R.artScale(ctx)),
            SizedBox(height: R.gap(ctx, 12)),
            Text(c.name(AppState.I.arabic),
                style: ts(size: 24, weight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              S.t('${c.players.length} لاعب · متوسط التقييم ${rating1(c.rating)}',
                  '${c.players.length} players · avg rating ${rating1(c.rating)}'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
            ),
            const SizedBox(height: 8),
            Text(
              S.t('اختيار النادي نهائي، وهتكمّل بيه الموسم',
                  'Your club choice is final for the season'),
              textAlign: TextAlign.center,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
            ),
          ],
        ),
        footer: GoldButton(
              label: S.t('ابدأ بالموسم', 'Start the season'),
              onTap: () async {
                final ok = await AppState.I.pickClub(c);
                if (!ok) {
                  if (ctx.mounted) {
                    final failed =
                        AppState.I.lastClaim == ClaimOutcome.failed;
                    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                      content: Text(failed
                          ? S.t('مش قادر أوصل للسيرفر. جرّب تاني بعد شوية.',
                              'Cannot reach the server. Try again in a moment.')
                          : S.t('النادي ده حد خده قبلك. اختار نادي تاني.',
                              'Another manager already took this club. Pick another one.')),
                    ));
                  }
                  return;
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
      ),
    );
  }
}
