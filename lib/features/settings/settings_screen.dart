import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _versionTaps = 0;
  bool _admin = false;
  bool _resetting = false;

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
        trailing: const LangToggle(),
                title: S.t('الإعدادات', 'Settings'),
                subtitle: S.t('الحساب والتفضيلات', 'Account and preferences'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('الحساب', 'Account'),
                              style: ts(size: 18, weight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          Text(
                              (s.user?.email ?? '').contains('@')
                                  ? s.user!.email
                                  : (s.user?.name ?? '—'),
                              style: ts(size: 16, weight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          ClubNameLine(
                            S.t('النادي: ${s.club?.name(s.arabic) ?? '—'}',
                                'Club: ${s.club?.name(s.arabic) ?? '—'}'),
                            club: s.club,
                            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _row(
                      S.t('اللغة', 'Language'),
                      S.t('عربي', 'Arabic'),
                      onTap: () {
                        s.toggleLang();
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () async {
                          await s.signOut();
                          if (context.mounted) {
                            Navigator.of(context).popUntil((r) => r.isFirst);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: C.red),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(S.t('تسجيل الخروج', 'Sign out'),
                            style: ts(
                                size: 16, weight: FontWeight.w700, color: C.red)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _versionTaps++;
                        if (_versionTaps >= 7 && !_admin) {
                          setState(() => _admin = true);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(appVersion,
                            textAlign: TextAlign.center,
                            style: numStyle(size: 15, color: C.muted)),
                      ),
                    ),
                    if (_admin) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: _resetting ? null : _resetSeason,
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: C.red),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(
                              S.t('تصفير الموسم — مرة واحدة عند الإطلاق',
                                  'Reset the season — once, at launch'),
                              style: ts(
                                  size: 16, weight: FontWeight.w700, color: C.red)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resetSeason() async {
    final s = AppState.I;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.surface,
        title: Text(S.t('تصفير الموسم', 'Reset the season'),
            style: ts(size: 19, weight: FontWeight.w700)),
        content: Text(
            S.t(
                'هيتشال: بداية الموسم ونتايج كل الجولات وحجوزات الأندية والتجسس وبروفايل النادي. الموسم الجديد يبدأ من أول واحد يسجّل.',
                'This clears the season start, every round result, the club bookings, the scouting records and the club profile. The new season starts with the first manager who signs.'),
            style: ts(size: 16, weight: FontWeight.w400, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.t('إلغاء', 'Cancel'),
                style: ts(size: 16, color: C.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.t('صفّر', 'Reset'),
                style: ts(size: 16, weight: FontWeight.w700, color: C.red)),
          ),
        ],
      ),
    );
    if (sure != true) return;
    setState(() => _resetting = true);
    final ok = await s.resetSeasonForLaunch();
    if (!mounted) return;
    setState(() {
      _resetting = false;
      _admin = false;
      _versionTaps = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: C.surface2,
      content: Text(
          ok
              ? S.t('الموسم اتصفّر. الموسم الجديد يبدأ من أول تسجيل.',
                  'Season reset. The new season starts with the first sign up.')
              : S.t('السيرفر مش متاح — اتصفّر المحلي بس.',
                  'The server was not reachable — only this device was cleared.'),
          style: ts(size: 15, weight: FontWeight.w600)),
    ));
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Widget _row(String title, String value, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                Expanded(child: Text(title, style: ts(size: 16, weight: FontWeight.w600))),
                Text(value,
                    style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _toggle(String title, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: C.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.line),
        ),
        child: Row(
          children: [
            Expanded(child: Text(title, style: ts(size: 16, weight: FontWeight.w600))),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: C.accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _choice(String title, List<List<String>> opts, String current, ValueChanged<String> onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: ts(size: 17, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final o in opts)
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Material(
                    color: current == o[0]
                        ? C.accent.withValues(alpha: 0.16)
                        : C.surface.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onPick(o[0]),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: current == o[0] ? C.accent : C.line),
                        ),
                        child: Text(o[1],
                            style: ts(
                                size: 15,
                                weight: current == o[0]
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: current == o[0] ? C.accentSoft : C.muted)),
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
}
