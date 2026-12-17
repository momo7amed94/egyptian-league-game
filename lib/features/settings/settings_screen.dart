import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notifications = true;
  bool sound = true;
  String difficulty = 'normal';
  String matchSpeed = 'normal';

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
                          Text(
                            S.t('النادي: ${s.club?.name(s.arabic) ?? '—'}',
                                'Club: ${s.club?.name(s.arabic) ?? '—'}'),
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
                    _toggle(S.t('الإشعارات', 'Notifications'), notifications,
                        (v) => setState(() => notifications = v)),
                    _toggle(S.t('الأصوات', 'Sound'), sound,
                        (v) => setState(() => sound = v)),
                    const SizedBox(height: 12),
                    _choice(
                      S.t('الصعوبة', 'Difficulty'),
                      [
                        ['easy', S.t('سهل', 'Easy')],
                        ['normal', S.t('عادي', 'Normal')],
                        ['hard', S.t('صعب', 'Hard')],
                      ],
                      difficulty,
                      (v) => setState(() => difficulty = v),
                    ),
                    const SizedBox(height: 12),
                    _choice(
                      S.t('سرعة الماتش', 'Match speed'),
                      [
                        ['fast', S.t('سريع', 'Fast')],
                        ['normal', S.t('عادي', 'Normal')],
                      ],
                      matchSpeed,
                      (v) => setState(() => matchSpeed = v),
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
