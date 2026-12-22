import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../home/home_screen.dart';
import '../../data/app_state.dart';

class AppShell extends StatefulWidget {
  final int initialTab;
  const AppShell({super.key, this.initialTab = 0});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {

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
    const page = HomeScreen();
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
              builder: (context, _) => page,
            ),
          ),
        ],
      ),
    );
  }}
