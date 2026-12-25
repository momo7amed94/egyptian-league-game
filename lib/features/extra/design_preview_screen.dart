import 'package:flutter/material.dart';
import '../../core/responsive.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';

/// A gallery of the app's own design system: every control, in every state,
/// laid out at the current screen size. This is the page the manager reviews
/// before the components go into the real screens.
class DesignPreviewScreen extends StatefulWidget {
  const DesignPreviewScreen({super.key});

  @override
  State<DesignPreviewScreen> createState() => _DesignPreviewScreenState();
}

class _DesignPreviewScreenState extends State<DesignPreviewScreen> {
  int _tab = 0;
  bool _loading = false;
  bool _on = true;

  void _act(String what) {
    setState(() => _last = what);
  }

  String _last = '—';

  @override
  Widget build(BuildContext context) {
    final cols = switch (R.of(context)) {
      ScreenClass.phone => 2,
      ScreenClass.tablet => 3,
      ScreenClass.web => 4,
    };
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              const ScreenHeader(
                title: 'نظام التصميم',
                subtitle: 'Buttons · cards · chips · tiles — كل حالة',
              ),
              _section('الأزرار', 'Buttons'),
              _grid(cols, [
                AppButton(
                  label: 'زر أساسي',
                  icon: Icons.play_arrow_rounded,
                  onTap: () => _act('primary'),
                ),
                AppButton.secondary(
                  label: 'زر ثانوي',
                  icon: Icons.tune,
                  onTap: () => _act('secondary'),
                ),
                AppButton.ghost(
                  label: 'زر شفاف',
                  onTap: () => _act('ghost'),
                ),
                AppButton(
                  label: 'تحميل',
                  loading: true,
                  onTap: () {},
                ),
                const AppButton(label: 'معطّل'),
              ]),
              _section('أحجام', 'Sizes'),
              _grid(cols, [
                AppButton(
                  label: 'كبير',
                  size: AppButtonSize.large,
                  icon: Icons.play_arrow_rounded,
                  onTap: () => _act('large'),
                ),
                AppButton.secondary(
                  label: 'متوسط',
                  size: AppButtonSize.medium,
                  onTap: () => _act('medium'),
                ),
                AppButton.ghost(
                  label: 'صغير',
                  size: AppButtonSize.small,
                  trailingIcon: Icons.arrow_back,
                  onTap: () => _act('small'),
                ),
              ]),
              _section('أزرار أيقونات', 'Icon buttons'),
              Wrap(spacing: 12, runSpacing: 12, children: [
                AppIconButton(
                  icon: Icons.notifications_none,
                  tooltip: 'إشعارات',
                  onTap: () => _act('bell'),
                ),
                AppIconButton(
                  icon: Icons.share_outlined,
                  tooltip: 'مشاركة',
                  onTap: () => _act('share'),
                ),
                AppIconButton(
                  icon: Icons.bookmark_border,
                  filled: false,
                  tooltip: 'حفظ',
                  onTap: () => _act('save'),
                ),
                const AppIconButton(icon: Icons.lock_outline, tooltip: 'مقفول'),
              ]),
              _section('الكروت', 'Cards'),
              _grid(cols, [
                AppCard(
                  onTap: () => _act('card'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('كارت قابل للدوس',
                          style: ts(size: 16, weight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('بيفتح حاجة فعلية',
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted)),
                    ],
                  ),
                ),
                AppCard(
                  selected: true,
                  onTap: () => _act('selected'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('كارت مختار',
                          style: ts(size: 16, weight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('حالة الاختيار',
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted)),
                    ],
                  ),
                ),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('كارت ثابت',
                          style: ts(size: 16, weight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('للعرض بس',
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted)),
                    ],
                  ),
                ),
              ]),
              _section('شرائح', 'Chips'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppChip(
                    label: 'الكل',
                    selected: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  AppChip(
                    label: 'حراس',
                    icon: Icons.sports_handball,
                    selected: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                  AppChip(
                    label: 'دفاع',
                    selected: _tab == 2,
                    onTap: () => setState(() => _tab = 2),
                  ),
                  AppChip(
                    label: 'وسط',
                    selected: _tab == 3,
                    onTap: () => setState(() => _tab = 3),
                  ),
                  AppChip(
                    label: 'هجوم',
                    selected: _tab == 4,
                    onTap: () => setState(() => _tab = 4),
                  ),
                  AppChip(label: 'مقفول', onTap: null),
                ],
              ),
              _section('بلاطات إحصائية', 'Stat tiles'),
              _grid(cols, [
                const StatTile(
                  label: 'الرصيد',
                  value: '٤٤٫١ مليون',
                  icon: Icons.account_balance_wallet_outlined,
                ),
                const StatTile(
                  label: 'الترتيب',
                  value: '٣',
                  icon: Icons.leaderboard_outlined,
                ),
                StatTile(
                  label: 'الجولة',
                  value: '٧',
                  icon: Icons.event_repeat,
                  accent: C.warning,
                ),
                const StatTile(
                  label: 'اللاعيبة',
                  value: '٣٧',
                  icon: Icons.groups_outlined,
                  accent: C.green,
                ),
              ]),
              _section('حالة التفاعل', 'Interaction'),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text('آخر أكشن: $_last',
                          style: ts(
                              size: 15,
                              weight: FontWeight.w600,
                              color: C.muted)),
                    ),
                    AppButton.ghost(
                      label: _loading ? '…' : 'اختبر التحميل',
                      onTap: () {
                        setState(() => _loading = true);
                        Future.delayed(const Duration(milliseconds: 1200), () {
                          if (mounted) setState(() => _loading = false);
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text('تبديل مباشر',
                          style: ts(size: 15, weight: FontWeight.w600)),
                    ),
                    Switch(
                      value: _on,
                      activeThumbColor: C.accentSoft,
                      onChanged: (v) => setState(() => _on = v),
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

  Widget _section(String ar, String en) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: C.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(ar, style: ts(size: 17, weight: FontWeight.w800)),
            const SizedBox(width: 8),
            Text(en,
                style:
                    ts(size: 15, weight: FontWeight.w400, color: C.faint)),
          ],
        ),
      );

  Widget _grid(int cols, List<Widget> items) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += cols) {
      final slice = items.sublist(i, (i + cols).clamp(0, items.length));
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = 0; j < cols; j++) ...[
              Expanded(
                child: j < slice.length ? slice[j] : const SizedBox.shrink(),
              ),
              if (j < cols - 1) const SizedBox(width: 10),
            ],
          ],
        ),
        ),
      ));
    }
    return Column(children: rows);
  }
}
