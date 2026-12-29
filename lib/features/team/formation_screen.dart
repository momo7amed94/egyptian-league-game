import 'package:egyptleague/data/positions.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/responsive.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../data/tactics.dart';
import '../../widgets/common.dart';
import 'player_screen.dart';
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

  /// One shape with the three lines it gives the current eleven, so the
  /// manager sees the effect before he picks it.
  /// One box that shows what is chosen now and opens its list.
  Widget _picker(
    BuildContext context, {
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Material(
      color: C.surface2.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: ts(
                            size: 15,
                            weight: FontWeight.w400,
                            color: C.muted)),
                    const SizedBox(height: 2),
                    Text(value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 18, weight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more, size: 20, color: C.accentSoft),
            ],
          ),
        ),
      ),
    );
  }

  /// The sixteen shapes, each with its own line strength, in a sheet that
  /// scrolls on a landscape phone.
  Future<void> _openShapeSheet(
      BuildContext context, AppState s, Club club) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: R.sheetMaxHeight(context),
        maxWidth: R.sheetMaxWidth(context),
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _shapeStrip(context, s),
          ],
        ),
      ),
    );
  }

  /// The five styles, each with how well it sits with the shape in hand.
  Future<void> _openStyleSheet(
      BuildContext context, AppState s, Club club) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: R.sheetMaxHeight(context),
        maxWidth: R.sheetMaxWidth(context),
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (ctx, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(S.t('الأسلوب', 'Style'),
                style: ts(size: 19, weight: FontWeight.w700)),
            const SizedBox(height: 4),
            const SizedBox.shrink(),
            const SizedBox(height: 10),
            for (final p in gamePlans) _styleRow(ctx, s, p),
          ],
        ),
      ),
    );
  }

  Widget _styleRow(BuildContext context, AppState s, GamePlan st) {
    final on = st.id == s.plan;
    final fit = planFitScore(st.id, s.formationCode);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: on ? C.accent.withValues(alpha: 0.18) : C.surface2.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            s.setStyle(st.id);
            Navigator.of(context).pop();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? C.accent : C.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(st.ar,
                          style: ts(
                              size: 17,
                              weight: on ? FontWeight.w800 : FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(st.descAr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text('+${(fit * 0.6).toStringAsFixed(1)}',
                    style: numStyle(
                        size: 17, color: on ? C.accentSoft : C.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _shapeStrip(BuildContext context, AppState s) => _ShapeStrip(s);

  Widget _build(BuildContext context, AppState s) {
    final club = s.club;
    if (club == null) return const SizedBox.shrink();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: IgnorePointer(
                  // The screenshot build stays clickable so the pick list can
                  // be checked; the shipped build keeps the lock.
                  ignoring:
                      s.lineupLocked && !const bool.fromEnvironment('DEMO'),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // A wide screen has the room to stand the pitch beside
                      // the controls instead of stacking them: the pitch is
                      // tall and narrow, so beside them it can be twice the
                      // size it gets in one column.
                      // A phone in landscape has the width for the controls
                      // beside the pitch, so the screen is not a narrow strip
                      // in the middle with empty sides (محمد، ٢٨ ديسمبر ٢٠٢٦).
                      final wide = box.maxWidth >= 700;
                      // The pitch takes the whole height it is given: on a
                      // phone that is the screen, on a wide one it is the
                      // column beside the controls.
                      final pitchH = wide
                          ? (box.maxHeight - 96).clamp(240.0, 2000.0)
                          : (box.maxHeight - 96).clamp(240.0, 2000.0);
                      // The pitch takes the whole width it is given, not a
                      // narrow strip in the middle of the screen (محمد،
                      // ٢٨ ديسمبر ٢٠٢٦: «الملعب يملا الشاشة»).
                      final pitch = SizedBox(
                        height: pitchH,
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
                                    child: CustomPaint(
                                      painter: _PitchPainter(),
                                    ),
                                  ),
                                  for (final slot in s.slots)
                                    _slotChip(context, slot),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                      // The lock notice sits above the pitch, where a manager
                      // looks first.
                      final lockBlock = <Widget>[
                        if (s.lineupLocked) ...[
                        Row(
                          children: [
                            const Icon(
                              Icons.lock_outline,
                              color: C.accentSoft,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              S.t('التشكيلة مقفولة', 'Lineup locked'),
                              style: ts(
                                size: 15,
                                weight: FontWeight.w700,
                                color: C.accentSoft,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      ];
                      final controls = <Widget>[
                      const SizedBox(height: 16),
                      _sectionTitle(S.t('الشكل والأسلوب', 'Shape and style')),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _picker(
                              context,
                              label: S.t('التشكيل', 'Formation'),
                              value: _iso(s.formationCode),
                              onTap: () => _openShapeSheet(context, s, club),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _picker(
                              context,
                              label: S.t('الأسلوب', 'Style'),
                              value: s.stylePlan.ar,
                              onTap: () => _openStyleSheet(context, s, club),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GoldButton(
                        label: S.t(
                          'التكتيك (خطة اللعب والسلايدرات)',
                          'Tactics (plan and sliders)',
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TacticsScreen(),
                          ),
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
                            style: ts(size: 16, weight: FontWeight.w700),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: C.accentSoft,
                            side: const BorderSide(color: C.accent),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.emptySlotsCount == 0
                            ? S.t(
                                'التشكيلة كاملة — 11 لاعب.',
                                'The eleven is complete.',
                              )
                            : S.t(
                                'فاضي ${arSlot(s.emptySlotsCount)} من 11.',
                                '${s.emptySlotsCount} of 11 slots are empty. The button puts every player in his own position, best rated first.',
                              ),
                        textAlign: TextAlign.center,
                        style: ts(
                          size: 15,
                          weight: FontWeight.w400,
                          color: C.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text(
                            S.t('البنش', 'Bench'),
                            style: ts(size: 17, weight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${s.benchPlayersFor(club).length}/7',
                            style: numStyle(
                              size: 15,
                              weight: FontWeight.w700,
                              color: C.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final p in s.benchPlayersFor(club))
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PlayerScreen(player: p),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: C.rowDivider),
                              ),
                            ),
                            child: Row(
                              children: [
                                PlayerAvatar(player: p, size: 40),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.arabic ? p.ar : p.en,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ts(
                                          size: 16,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        _posOf(p),
                                        style: ts(
                                          size: 15,
                                          weight: FontWeight.w400,
                                          color: C.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 40,
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${p.rating}',
                                    style: numStyle(
                                      size: 16,
                                      color: C.accentSoft,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      for (var i = s.benchPlayersFor(club).length; i < 7; i++)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 10,
                          ),
                          decoration: BoxDecoration(
                            color: C.surface.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: C.accentSoft.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: C.surface2,
                                  border: Border.all(
                                    color: C.accentSoft.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.add,
                                  size: 18,
                                  color: C.muted,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                S.t('خانة دكة فاضية', 'Empty bench place'),
                                style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      GoldButton(
                        label: S.t('تمام', 'Done'),
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      ];
                      if (!wide) {
                        return ListView(
                          padding: EdgeInsets.zero,
                          children: [
                                          ScreenHeader(
                trailing: const LangToggle(),
                title: S.t('التشكيل والتكتيك', 'Lineup & tactics'),
                subtitleWidget: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClubBadge(club: club, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      S.t(
                        '${club.name(s.arabic)} · ${_iso(s.formationCode)}',
                        '${club.name(s.arabic)} · ${s.formationCode}',
                      ),
                      style: ts(
                          size: 15, weight: FontWeight.w400, color: C.muted),
                    ),
                  ],
                ),
                leading: GoldChip(label: _iso(s.formationCode)),
              ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: lockBlock,
                            ),
                          ),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 0, 16, 20),
                              child: Column(children: [pitch, ...controls]),
                            ),
                          ],
                        );
                      }
                      return ListView(
                        padding: EdgeInsets.zero,
                        children: [
                                        ScreenHeader(
                trailing: const LangToggle(),
                title: S.t('التشكيل والتكتيك', 'Lineup & tactics'),
                subtitleWidget: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClubBadge(club: club, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      S.t(
                        '${club.name(s.arabic)} · ${_iso(s.formationCode)}',
                        '${club.name(s.arabic)} · ${s.formationCode}',
                      ),
                      style: ts(
                          size: 15, weight: FontWeight.w400, color: C.muted),
                    ),
                  ],
                ),
                leading: GoldChip(label: _iso(s.formationCode)),
              ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: lockBlock,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                            child: SizedBox(
                              height: (box.maxHeight - 96)
                                  .clamp(240.0, 2000.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  pitch,
                                  const SizedBox(width: 16),
                                  Expanded(
                                      child: ListView(children: controls)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, [String? trailing]) => Row(
    children: [
      Flexible(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ts(size: 18, weight: FontWeight.w700),
        ),
      ),
      if (trailing != null) ...[
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            trailing,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
        ),
      ],
    ],
  );

  Widget _chip({
    required String label,
    required bool on,
    required VoidCallback onTap,
  }) {
    return Material(
      color: on
          ? C.accent.withValues(alpha: 0.18)
          : C.surface.withValues(alpha: 0.85),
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
          child: const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _styleCard(BuildContext context) {
    final s = AppState.I;
    final st = s.stylePlan;
    final fit = s.formationFit;
    final (String fitText, Color fitColor) = switch (fit >= 1.0) {
      true => (
        S.t(
          'الأسلوب ده بيناسب التشكيلة دي، وبياخد زيادة بسيطة في الأداء.',
          'This style fits this formation — small performance boost.',
        ),
        const Color(0xFF4FD08A),
      ),
      -1 => (
        S.t(
          '',
          'This style clashes with this formation — small performance hit.',
        ),
        const Color(0xFFE0685A),
      ),
      _ => (
        S.t(
          '',
          'This style is neutral with this formation.',
        ),
        C.muted,
      ),
    };
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.arabic ? st.ar : st.en,
                  style: ts(size: 17, weight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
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
                  style: ts(size: 15, weight: FontWeight.w600, color: fitColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            st.descAr,
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
          const SizedBox(height: 10),
          Text(
            fitText,
            style: ts(size: 15, weight: FontWeight.w600, color: fitColor),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final code in st.goodFormations.take(6))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: C.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _iso(code),
                    style: ts(
                      size: 15,
                      weight: FontWeight.w400,
                      color: C.muted,
                    ),
                  ),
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
    // The slot keeps its own name: the manager has to see what the place
    // asks for, not only who is standing in it.
    final slotLabel = S.t(slot.labelAr, slot.labelEn);
    final fits = p == null || p.grp == slot.group;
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
              behavior: HitTestBehavior.opaque,
              key: ValueKey('slot-tile-${slot.key}'),
              onTap: () => _pick(context, slot),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: C.bg.withValues(alpha: 0.55),
                          border: Border.all(
                            color: cand.isEmpty ? C.accentSoft : col,
                            width: 2,
                          ),
                        ),
                        child: p == null
                            ? Container(
                                width: 40,
                                height: 40,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: C.surface2,
                                ),
                                child: const Icon(
                                  Icons.add,
                                  size: 20,
                                  color: C.muted,
                                ),
                              )
                            : PlayerAvatar(player: p, size: 40),
                      ),
                      if (p != null)
                        Positioned(
                          bottom: -2,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: C.bg,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: col),
                            ),
                            child: Text(
                              p.shirt?.toString() ?? '—',
                              style: numStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: col,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: C.bg.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 86),
                          child: Text(
                            p == null
                                ? S.t('اختر', 'Pick')
                                : _short(s.arabic ? p.ar : p.en),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            style: ts(
                              size: 15,
                              weight: FontWeight.w700,
                              height: 1.05,
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 86),
                          child: Text(
                            slotLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: fits ? C.muted : C.accentSoft,
                              height: 1.05,
                            ),
                          ),
                        ),
                      ],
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
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: C.accent,
                    border: Border.all(color: C.accentSoft, width: 2),
                  ),
                  child: Text(
                    p.shirt?.toString() ?? '',
                    style: ts(
                      size: 17,
                      weight: FontWeight.w700,
                      color: C.surface,
                    ),
                  ),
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

  /// The shape as the manager reads it: the Arabic name, never the internal
  /// code (محمد، ٢٨ ديسمبر ٢٠٢٦: «التسمية عربي فقط»).
  String _iso(String code) => '\u2066${formationFor(code).nameAr}\u2069';

  String _posOf(Player p) => AppState.I.arabic ? posNameAr(p.posAr, p.pos) : p.pos;

  String _short(String full) {
    final parts = full.trim().split(RegExp(r'\s+'));
    final last = parts.length > 1 ? parts.last : parts.first;
    return last.length <= 9 ? last : last.substring(0, 9);
  }

  void _pick(BuildContext context, Slot slot) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return;
    // Best first: the rating is what a manager picks on, so the strongest man
    // for the slot sits at the top of the list instead of wherever he is in
    // the squad order.
    final pool = club.ofGroup(slot.group)
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.surface,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: R.sheetMaxHeight(context),
        maxWidth: R.sheetMaxWidth(context),
      ),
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
                  Text(
                    S.t(slot.labelAr, slot.labelEn),
                    style: ts(size: 20, weight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    S.t(arPlayer(pool.length), '${pool.length} players'),
                    style: ts(
                      size: 15,
                      weight: FontWeight.w400,
                      color: C.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (pool.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
                child: const SizedBox.shrink(),
              )
            else
            Flexible(
              child: Scrollbar(
                thumbVisibility: true,
                child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                itemCount: pool.length,
                itemBuilder: (c, i) {
                  final p = pool[i];
                  final selected = s.lineup[slot.key] == p.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  PlayerAvatar(player: p, size: 52),
                                  Positioned(
                                    bottom: -2,
                                    right: -4,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: C.bg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: ratingColor(p.rating),
                                        ),
                                      ),
                                      child: Text(
                                        p.shirt?.toString() ?? '—',
                                        style: numStyle(
                                          size: 15,
                                          weight: FontWeight.w700,
                                          color: ratingColor(p.rating),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.arabic ? p.ar : p.en,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ts(
                                        size: 16,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_posOf(p)} · ${p.age ?? '—'} ${S.t('سنة', 'yrs')} · ${egpShort(s.marketValue(p))}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ts(
                                        size: 15,
                                        weight: FontWeight.w400,
                                        color: C.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        _ability(
                                          S.t('لياقة', 'Fit'),
                                          pct(s.fitnessPct(p.id)),
                                        ),
                                        const SizedBox(width: 10),
                                        _ability(
                                          S.t('مزاج', 'Morale'),
                                          pct(s.moralePct(p.id)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        _tag(
                                          p.grp == slot.group
                                              ? S.t('مركزه صح', 'Right position')
                                              : S.t('مش مركزه', 'Out of position'),
                                          ok: p.grp == slot.group,
                                        ),
                                        const SizedBox(width: 6),
                                        _tag(
                                          s.injured(p.id)
                                              ? S.t('مصاب', 'Injured')
                                              : s.suspended(p.id)
                                                  ? S.t('موقوف', 'Suspended')
                                                  : S.t('جاهز', 'Available'),
                                          ok: s.available(p.id),
                                        ),
                                        const SizedBox(width: 6),
                                        _tag(
                                          s.isStarting(p)
                                              ? S.t('أساسي', 'Starting')
                                              : S.t('دكة', 'Bench'),
                                          ok: s.isStarting(p),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                children: [
                                  RatingPill(rating: p.rating, size: 42),
                                  const SizedBox(height: 2),
                                  Text(
                                    S.t('القوة', 'Rating'),
                                    style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(String label, {required bool ok}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: (ok ? C.accent : C.muted).withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: (ok ? C.accentSoft : C.muted).withValues(alpha: 0.55),
          ),
        ),
        child: Text(
          label,
          style: ts(
            size: 15,
            weight: FontWeight.w700,
            color: ok ? C.accentSoft : C.muted,
          ),
        ),
      );

  Widget _ability(String k, String v) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '$k ',
        style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
      ),
      Text(
        v,
        style: numStyle(size: 15, weight: FontWeight.w700, color: C.accentSoft),
      ),
    ],
  );
}

class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(20),
    );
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
      Offset(6, size.height / 2),
      Offset(size.width - 6, size.height / 2),
      line,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.14,
      line,
    );

    final boxW = size.width * 0.58;
    final boxH = size.height * 0.14;
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, 6, boxW, boxH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        (size.width - boxW) / 2,
        size.height - 6 - boxH,
        boxW,
        boxH,
      ),
      line,
    );

    final gW = size.width * 0.3;
    final gH = size.height * 0.055;
    canvas.drawRect(Rect.fromLTWH((size.width - gW) / 2, 6, gW, gH), line);
    canvas.drawRect(
      Rect.fromLTWH((size.width - gW) / 2, size.height - 6 - gH, gW, gH),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


/// The shape picker: one big box of numbers you swipe through. Swiping changes
/// the shape on the pitch, and every number appears once — the versions of the
/// shape sit under the box, never on the card (محمد، ٢٩ ديسمبر ٢٠٢٦).
class _ShapeStrip extends StatefulWidget {
  final AppState s;
  const _ShapeStrip(this.s);
  @override
  State<_ShapeStrip> createState() => _ShapeStripState();
}

class _ShapeStripState extends State<_ShapeStrip> {
  final List<Formation> bases =
      formations.where((f) => !f.code.contains('|')).toList();
  late final PageController _controller;
  late int _i;

  @override
  void initState() {
    super.initState();
    final cur = widget.s.formationCode.split('|').first;
    final at = bases.indexWhere((f) => f.code == cur);
    _i = at < 0 ? 0 : at;
    _controller = PageController(viewportFraction: 0.42, initialPage: _i);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final base = bases[_i].code;
    final versions = formations
        .where((f) => f.code == base || f.code.startsWith('$base|'))
        .toList();
    return Column(
      children: [
        SizedBox(
          height: 250,
          child: PageView.builder(
            controller: _controller,
            itemCount: bases.length,
            onPageChanged: (i) {
              setState(() => _i = i);
              s.setFormation(bases[i].code);
            },
            itemBuilder: (_, i) {
              final f = bases[i];
              final on = i == _i;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    s.setFormation(f.code);
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? C.accent.withValues(alpha: 0.18) : C.surface2,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: on ? C.accent : C.line, width: on ? 2 : 1),
                    ),
                    child: Text(
                      f.code,
                      style: numStyle(
                        size: 46,
                        weight: FontWeight.w800,
                        color: on ? C.accentSoft : C.cream,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (versions.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              for (final v in versions)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      s.setFormation(v.code);
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: v.code == s.formationCode
                            ? C.accent.withValues(alpha: 0.18)
                            : C.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: v.code == s.formationCode ? C.accent : C.line),
                      ),
                      child: Text(
                        versionArOf(v.code).isEmpty
                            ? S.t('أساسي', 'Base')
                            : versionArOf(v.code),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(
                            size: 15,
                            weight: FontWeight.w600,
                            color: v.code == s.formationCode
                                ? C.accentSoft
                                : C.cream),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
