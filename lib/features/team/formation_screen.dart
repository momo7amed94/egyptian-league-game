import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import 'tactics_screen.dart';

class FormationScreen extends StatelessWidget {
  const FormationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => _build(context, s),
    );
  }

  String _groupAr(String g) {
    switch (g) {
      case 'GK':
        return S.t('حارس', 'GK');
      case 'DEF':
        return S.t('دفاع', 'DEF');
      case 'MID':
        return S.t('وسط', 'MID');
      default:
        return S.t('هجوم', 'FWD');
    }
  }

  Widget _build(BuildContext context, AppState s) {
    final club = s.club;
    if (club == null) return const SizedBox.shrink();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                trailing: const LangToggle(),
                title: S.t('التشكيل والتكتيك', 'Lineup & tactics'),
                subtitle: S.t('${club.name(s.arabic)} · ${_iso(s.formationCode)}',
                    '${club.name(s.arabic)} · ${s.formationCode}'),
                leading: GoldChip(label: _iso(s.formationCode)),
              ),
              Expanded(
                child: IgnorePointer(
                  ignoring: s.lineupLocked,
                  child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  children: [
                    if (s.lineupLocked) ...[
                      CardBox(
                        color: C.surface2,
                        child: Row(
                          children: [
                            const Icon(Icons.lock_outline, color: C.accentSoft, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                S.t('الماتش بدأ — التشكيلة مقفولة لحد ما الماتش يخلص.',
                                    'Kick off — the lineup is locked until full time.'),
                                style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      height: (MediaQuery.of(context).size.height * 0.50)
                          .clamp(320.0, 560.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: 360,
                            height: 600,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                    child: CustomPaint(painter: _PitchPainter())),
                                for (final slot in s.slots) _slotChip(context, slot),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      S.t('اسحب أي لاعب على مركز تاني وبدّل مكانه.',
                          'Drag a player onto another slot to swap them.'),
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle(S.t('التشكيلة', 'Formation'),
                        S.t('${formations.length} تشكيلة', '${formations.length} shapes')),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 46,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: formations.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (c, i) {
                          final f = formations[i];
                          final on = f.code == s.formationCode;
                          return _chip(
                            label: _iso(f.code),
                            on: on,
                            onTap: () => s.setFormation(f.code),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    GoldButton(
                      label: S.t('التكتيك (خطة اللعب والسلايدرات)', 'Tactics (plan and sliders)'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TacticsScreen()),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 50,
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: s.fillLineupByPosition,
                        icon: const Icon(Icons.auto_fix_high, size: 20),
                        label: Text(
                            S.t('ملء تلقائي', 'Fill automatically'),
                            style: ts(size: 16, weight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: C.accentSoft,
                          side: const BorderSide(color: C.accent),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.emptySlotsCount == 0
                          ? S.t('التشكيلة كاملة — 11 لاعب.', 'The eleven is complete.')
                          : S.t('فاضي ${s.emptySlotsCount} خانة من 11. الزرار بيحط كل لاعب في مركزه الأصلي، والأعلى تقييم في كل مركز.',
                              '${s.emptySlotsCount} of 11 slots are empty. The button puts every player in his own position, best rated first.'),
                      textAlign: TextAlign.center,
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.4),
                    ),
                    const SizedBox(height: 18),
                    Text(S.t('البنش · 7 لاعيبة', 'Bench · 7 players'),
                        style: ts(size: 17, weight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    for (final p in s.benchFor(club, human: true))
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: C.rowDivider))),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 40,
                              child: Text('${p.rating}',
                                  style: numStyle(size: 15, color: C.accentSoft)),
                            ),
                            Expanded(
                              child: Text(s.arabic ? p.nameAr : p.nameEn,
                                  style: ts(size: 16, weight: FontWeight.w600)),
                            ),
                            Text(_groupAr(p.group),
                                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    GoldButton(
                      label: S.t('حفظ التشكيل', 'Save lineup'),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(S.t('التشكيل اتحفظ', 'Lineup saved')),
                            backgroundColor: C.surface2,
                          ),
                        );
                        Navigator.of(context).maybePop();
                      },
                    ),
                  ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String trailing) => Row(
        children: [
          Text(title, style: ts(size: 18, weight: FontWeight.w700)),
          const Spacer(),
          Text(trailing, style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
        ],
      );

  Widget _chip({required String label, required bool on, required VoidCallback onTap}) {
    return Material(
      color: on ? C.accent.withValues(alpha: 0.18) : C.surface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? C.accent : C.line),
          ),
          child: Text(label,
              style: ts(
                  size: 16,
                  weight: on ? FontWeight.w700 : FontWeight.w400,
                  color: on ? C.accentSoft : C.muted)),
        ),
      ),
    );
  }

  Widget _styleCard(BuildContext context) {
    final s = AppState.I;
    final st = s.style;
    final fit = s.formationFit;
    final (String fitText, Color fitColor) = switch (fit) {
      1 => (
          S.t('الأسلوب ده بيناسب التشكيلة دي، وبياخد زيادة بسيطة في الأداء.',
              'This style fits this formation — small performance boost.'),
          const Color(0xFF4FD08A)
        ),
      -1 => (
          S.t('الأسلوب ده مش بيناسب التشكيلة دي، وبيقلل الأداء شوية.',
              'This style clashes with this formation — small performance hit.'),
          const Color(0xFFE0685A)
        ),
      _ => (
          S.t('الأسلوب ده مقبول مع التشكيلة دي، مفيش زيادة ولا نقص.',
              'This style is neutral with this formation.'),
          C.muted
        ),
    };
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(s.arabic ? st.ar : st.en,
                    style: ts(size: 17, weight: FontWeight.w700)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: fitColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: fitColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                    switch (fit) {
                      1 => S.t('مناسب', 'Fits'),
                      -1 => S.t('مش مناسب', 'Clash'),
                      _ => S.t('متوازن', 'Neutral'),
                    },
                    style: ts(size: 15, weight: FontWeight.w600, color: fitColor)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(s.arabic ? st.descAr : st.descEn,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          const SizedBox(height: 10),
          Text(fitText, style: ts(size: 15, weight: FontWeight.w600, color: fitColor)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final code in st.good.take(6))
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: C.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_iso(code),
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _slotChip(BuildContext context, Slot slot) {
    final s = AppState.I;
    final p = s.playerIn(slot.key);
    final col = ratingColor(p?.rating);
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      bottom: 0,
      child: Align(
        alignment: Alignment(slot.x * 2 - 1, slot.y * 2 - 1),
        child: DragTarget<String>(
          onAcceptWithDetails: (d) => s.swapSlots(d.data, slot.key),
          builder: (ctx, cand, rej) {
            final chip = GestureDetector(
              onTap: () => _pick(context, slot),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: C.bg.withValues(alpha: cand.isEmpty ? 0.72 : 0.92),
                      border: Border.all(
                          color: cand.isEmpty ? col : C.accentSoft, width: 2),
                    ),
                    child: Text(p?.shirt?.toString() ?? '—',
                        style: ts(size: 15, weight: FontWeight.w700, color: col)),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: C.bg.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 76),
                      child: Text(
                        p == null ? S.t('اختر', 'Pick') : _short(s.arabic ? p.ar : p.en),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: ts(size: 15, weight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            );
            if (p == null) return chip;
            return Draggable<String>(
              data: slot.key,
              feedback: Material(
                color: Colors.transparent,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: C.accent,
                    border: Border.all(color: C.accentSoft, width: 2),
                  ),
                  child: Text(p.shirt?.toString() ?? '',
                      style: ts(size: 17, weight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.35, child: chip),
              child: chip,
            );
          },
        ),
      ),
    );
  }

  String _iso(String code) => '\u2066$code\u2069';

  String _short(String full) {
    final parts = full.trim().split(RegExp(r'\s+'));
    final last = parts.length > 1 ? parts.last : parts.first;
    return last.length <= 9 ? last : last.substring(0, 9);
  }

  void _pick(BuildContext context, Slot slot) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return;
    final pool = club.ofGroup(slot.group);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Row(
                children: [
                  Text(S.t(slot.labelAr, slot.labelEn),
                      style: ts(size: 20, weight: FontWeight.w700)),
                  const Spacer(),
                  Text(S.t('${pool.length} لاعب', '${pool.length} players'),
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                itemCount: pool.length,
                itemBuilder: (c, i) {
                  final p = pool[i];
                  final selected = s.lineup[slot.key] == p.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: selected
                          ? C.accent.withValues(alpha: 0.12)
                          : C.surface2.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          s.setSlot(slot.key, p.id);
                          Navigator.of(ctx).pop();
                        },
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              RatingPill(rating: p.rating, size: 38),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(p.ar,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ts(size: 16, weight: FontWeight.w600)),
                              ),
                              Text(p.shirt?.toString() ?? '—',
                                  style: ts(size: 15, weight: FontWeight.w700, color: C.muted)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1C6B3A), Color(0xFF14502B)],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(r, bg);

    final stripe = Paint()..color = const Color(0x0FFFFFFF);
    for (var i = 0; i < 8; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height / 8 * i, size.width, size.height / 8),
        stripe,
      );
    }

    final line = Paint()
      ..color = const Color(0xB3FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6, 6, size.width - 12, size.height - 12),
        const Radius.circular(14),
      ),
      line,
    );

    canvas.drawLine(
        Offset(6, size.height / 2), Offset(size.width - 6, size.height / 2), line);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width * 0.14, line);

    final boxW = size.width * 0.58;
    final boxH = size.height * 0.14;
    canvas.drawRect(Rect.fromLTWH((size.width - boxW) / 2, 6, boxW, boxH), line);
    canvas.drawRect(
        Rect.fromLTWH((size.width - boxW) / 2, size.height - 6 - boxH, boxW, boxH), line);

    final gW = size.width * 0.3;
    final gH = size.height * 0.055;
    canvas.drawRect(Rect.fromLTWH((size.width - gW) / 2, 6, gW, gH), line);
    canvas.drawRect(
        Rect.fromLTWH((size.width - gW) / 2, size.height - 6 - gH, gW, gH), line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
