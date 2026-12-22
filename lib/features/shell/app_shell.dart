import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../home/home_screen.dart';
import '../matches/matches_screen.dart';
import '../team/team_screen.dart';
import '../league/league_screen.dart';
import '../market/market_screen.dart';
import '../../data/app_state.dart';

class AppShell extends StatefulWidget {
  final int initialTab;
  const AppShell({super.key, this.initialTab = 0});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _i = widget.initialTab;

  @override
  void initState() {
    super.initState();
    // What the server wrote for this club is the truth; ask for it on open.
    final s = AppState.I;
    unawaited(s.refreshRoundResult());
    unawaited(s.refreshEconomy());
    unawaited(s.refreshMarket());
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      HomeScreen(),
      MatchesScreen(),
      TeamScreen(),
      LeagueScreen(),
      MarketScreen(),
    ];
    return Scaffold(
      body: Column(
        children: [
          if (AppState.I.saveError != null)
            Material(
              color: C.red.withValues(alpha: 0.18),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off, size: 18, color: C.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          S.t('مش قادر أحفظ على السيرفر — التغيير على التليفون بس',
                              'Could not save to the server — this change is on the phone only'),
                          style: ts(size: 15, weight: FontWeight.w600, color: C.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListenableBuilder(
              listenable: AppState.I,
              builder: (context, _) => IndexedStack(index: _i, children: pages),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: C.bg,
          border: Border(top: BorderSide(color: C.barBorder)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _item(0, Icons.home_outlined, Icons.home, S.t('الرئيسية', 'Home')),
                _item(1, Icons.sports_soccer_outlined, Icons.sports_soccer, S.t('الماتشات', 'Matches')),
                _item(2, Icons.groups_outlined, Icons.groups, S.t('الفريق', 'Team')),
                _item(3, Icons.leaderboard_outlined, Icons.leaderboard, S.t('الدوري', 'League')),
                _item(4, Icons.storefront_outlined, Icons.storefront, S.t('السوق', 'Market')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(int i, IconData off, IconData on, String label) {
    final active = _i == i;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _i = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: active
                  ? C.accent.withValues(alpha: 0.20)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active
                    ? C.accent.withValues(alpha: 0.55)
                    : Colors.transparent,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  active ? on : off,
                  size: 21,
                  color: active ? C.tabActive : C.tabIdle,
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                    size: 15,
                    weight: active ? FontWeight.w700 : FontWeight.w400,
                    color: active ? C.tabActive : C.tabIdle,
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
