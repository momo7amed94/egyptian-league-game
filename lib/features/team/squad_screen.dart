import 'package:egyptleague/data/positions.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/responsive.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/formations.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'player_screen.dart';

/// The squad and the eleven on one landscape page: the pitch with its cards on
/// one side, the full list with its columns on the other.
class SquadScreen extends StatefulWidget {
  const SquadScreen({super.key});

  @override
  State<SquadScreen> createState() => _SquadScreenState();
}

class _SquadScreenState extends State<SquadScreen> {
  String _group = 'ALL';
  final _list = ScrollController();
  final _bench = ScrollController();

  @override
  void dispose() {
    _list.dispose();
    _bench.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ScreenShell(
            header: _topBar(context, club),
            body: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 11, child: _pitchPane(context, club)),
                      const SizedBox(width: 10),
                      Expanded(flex: 12, child: _listPane(context, club)),
                    ],
                  ),
                ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ top bar

  Widget _topBar(BuildContext context, Club club) {
    final s = AppState.I;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.barBorder)),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => Navigator.of(context).maybePop(),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.arrow_back, size: 20, color: C.cream),
            ),
          ),
          const SizedBox(width: 4),
          ClubBadge(club: club, size: 30),
          const SizedBox(width: 8),
          Flexible(
            child: Text(club.name(s.arabic),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 17, weight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: C.surface2,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.payments_outlined,
                    size: 15, color: C.accentSoft),
                const SizedBox(width: 5),
                Text(_money(s.budget),
                    style: numStyle(size: 15, weight: FontWeight.w700)),
              ],
            ),
          ),
          const Spacer(),
          Text(
            S.t(arPlayer(club.players.length), '${club.players.length}'),
            style: numStyle(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
          const SizedBox(width: 12),
          Text(
            '\u2066${s.formationCode}\u2069',
            style: numStyle(size: 15, weight: FontWeight.w700, color: C.cream),
          ),
          const SizedBox(width: 10),
          Text(
            '\u2066${s.startingXI.length}/11\u2069',
            style: numStyle(
              size: 15,
              weight: FontWeight.w700,
              color: s.startingXI.length < 11 ? C.accentSoft : C.green,
            ),
          ),
        ],
      ),
    );
  }

  String _money(int v) {
    if (v >= 1000000) {
      final m = v / 1000000;
      return '${m == m.roundToDouble() ? m.round() : m.toStringAsFixed(1)} مليون';
    }
    if (v >= 1000) return '${(v / 1000).round()} ألف';
    return '$v';
  }

  // --------------------------------------------------------------- pitch

  Widget _pitchPane(BuildContext context, Club club) {
    final s = AppState.I;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, box) {
              final compact = box.maxHeight < 430;
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: C.accentDeep, width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _Pitch())),
                    for (final slot in s.slots)
                      _slotChip(context, slot, compact: compact),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        _benchRow(context, club),
      ],
    );
  }

  Widget _slotChip(BuildContext context, Slot slot, {required bool compact}) {
    final s = AppState.I;
    final p = s.playerIn(slot.key);
    final col = p == null ? C.accentSoft : ratingColor(p.rating);
    final avatar = compact ? 22.0 : 34.0;
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      bottom: 0,
      child: Align(
        alignment: Alignment(slot.x * 2 - 1, slot.y * 2 - 1),
        child: GestureDetector(
          key: ValueKey('slot-tile-${slot.key}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _pick(context, slot),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: C.bg.withValues(alpha: 0.55),
                  border: Border.all(color: col, width: 1.5),
                ),
                child: p == null
                    ? Container(
                        width: avatar,
                        height: avatar,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: C.surface2,
                        ),
                        child: Icon(Icons.add,
                            size: avatar * 0.5, color: C.muted),
                      )
                    : PlayerAvatar(player: p, size: avatar),
              ),
              if (compact) ...[
                if (p != null)
                  Container(
                    margin: const EdgeInsets.only(top: 1),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: C.bg.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text('${p.rating}',
                        style: numStyle(
                            size: 15, weight: FontWeight.w700, color: col)),
                  ),
              ] else ...[
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: C.bg.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 152),
                    child: Text(
                      p == null
                          ? S.t('اختر', 'Pick')
                          : takeChars(s.arabic ? p.ar : p.en, 20),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: ts(size: 15, weight: FontWeight.w700, height: 1.2),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 1),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: C.bg.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 96),
                    child: Text(
                      p == null
                          ? S.t(slot.labelAr, slot.labelEn)
                          : S.t(posNameAr(p.posAr, p.pos), p.pos),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: ts(
                          size: 15,
                          weight: FontWeight.w400,
                          color: C.muted,
                          height: 1.25),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _benchRow(BuildContext context, Club club) {
    final s = AppState.I;
    final compact = MediaQuery.sizeOf(context).height < 460;
    final chipW = compact ? 150.0 : 196.0;
    final bench =
        s.startingXI.isEmpty ? const <Player>[] : s.benchPlayersFor(club);
    final slots = [...bench, for (var i = bench.length; i < 7; i++) null];
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.cardBorder),
      ),
      child: Row(
        children: [
          Text(S.t('البنش', 'Bench'),
              style: ts(size: 15.5, weight: FontWeight.w700, color: C.muted)),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: compact ? 30 : 34,
              child: bench.isEmpty
                  ? Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(S.t('فاضي', 'Empty'),
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.faint)),
                    )
                  : Stack(
                      children: [
                        ListView.separated(
                          padding: const EdgeInsetsDirectional.only(end: 18),
                          controller: _bench,
                          scrollDirection: Axis.horizontal,
                          itemCount: slots.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 6),
                          itemBuilder: (ctx, i) {
                            final p = slots[i];
                            if (p == null) {
                              return Container(
                                width: chipW,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: C.surface2.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                      color:
                                          C.accentSoft.withValues(alpha: 0.3)),
                                ),
                                child: Text(S.t('خانة', 'Slot'),
                                    style: ts(
                                        size: 15.5,
                                        weight: FontWeight.w400,
                                        color: C.faint)),
                              );
                            }
                            return InkWell(
                              borderRadius: BorderRadius.circular(9),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => PlayerScreen(player: p)),
                              ),
                              child: Container(
                                width: chipW,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: C.surface2,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(color: C.line),
                                ),
                                child: Row(
                                  children: [
                                    PlayerAvatar(
                                        player: p, size: compact ? 20 : 24),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        takeChars(s.arabic ? p.ar : p.en, 14),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ts(
                                            size: compact ? 12 : 13.5,
                                            weight: FontWeight.w600),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text('${p.rating}',
                                        style: numStyle(
                                            size: compact ? 12 : 13.5,
                                            weight: FontWeight.w700,
                                            color: ratingColor(p.rating))),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        PositionedDirectional(
                          end: 0,
                          top: 0,
                          bottom: 0,
                          width: 22,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: AlignmentDirectional.centerStart,
                                  end: AlignmentDirectional.centerEnd,
                                  colors: [
                                    C.surface,
                                    C.surface.withValues(alpha: 0)
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _listPane(BuildContext context, Club club) {
    final rows = club.players
        .where((p) => _group == 'ALL' || p.grp == _group)
        .toList()
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));

    return Container(
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.cardBorder),
      ),
      child: Column(
        children: [
          _filters(club),
          _columns(),
          const Divider(height: 1, color: C.rowDivider),
          Expanded(
            child: Scrollbar(
              controller: _list,
              thumbVisibility: true,
              thickness: 3,
              child: ListView.builder(
                controller: _list,
                itemCount: rows.length,
                itemBuilder: (ctx, i) => _playerRow(context, rows[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(Club club) {
    const groups = ['ALL', 'GK', 'DEF', 'MID', 'FWD'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
      child: Row(
        children: [
          for (final g in groups)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: Material(
                color:
                    _group == g ? C.accent.withValues(alpha: 0.2) : C.surface2,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => setState(() => _group = g),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                          color: _group == g ? C.accent : C.line),
                    ),
                    child: Text(
                      switch (g) {
                        'ALL' => S.t('الكل', 'All'),
                        'GK' => S.t('حراس', 'GK'),
                        'DEF' => S.t('دفاع', 'DEF'),
                        'MID' => S.t('وسط', 'MID'),
                        _ => S.t('هجوم', 'FWD'),
                      },
                      style: ts(
                        size: 15,
                        weight: _group == g ? FontWeight.w700 : FontWeight.w400,
                        color: _group == g ? C.accentSoft : C.cream,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
        ],
      ),
    );
  }

  int _count(Club club, String g) =>
      g == 'ALL' ? club.players.length : club.players.where((p) => p.grp == g).length;

  Widget _columns() {
    TextStyle h() => ts(size: 15, weight: FontWeight.w400, color: C.faint);
    Widget c(double w, String t) => SizedBox(
          width: w,
          child: Text(t, style: h(), textAlign: TextAlign.center),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 5),
      child: Row(
        children: [
          Expanded(child: Text(S.t('اللاعب', 'Player'), style: h())),
          c(86, S.t('مركز', 'Pos')),
          c(38, S.t('تقييم', 'Rt')),
          c(58, S.t('لياقة', 'Fit')),
          c(58, S.t('مزاج', 'Mor')),
        ],
      ),
    );
  }

  Widget _playerRow(BuildContext context, Player p) {
    final s = AppState.I;
    final starts = s.isStarting(p);
    Widget c(double w, Widget child) =>
        SizedBox(width: w, child: Center(child: child));
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PlayerScreen(player: p)),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        decoration: BoxDecoration(
          color: starts ? C.accentDeep.withValues(alpha: 0.45) : null,
          border: const Border(bottom: BorderSide(color: C.rowDivider)),
        ),
        child: Row(
          children: [
            PlayerAvatar(player: p, size: 26),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.arabic ? p.ar : p.en,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 16, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    S.t('${p.age ?? '—'} سنة', '${p.age ?? '—'} yrs'),
                    style: ts(
                        size: 15.5, weight: FontWeight.w400, color: C.faint),
                  ),
                ],
              ),
            ),
            c(
              86,
              Text(
                S.t(posNameAr(p.posAr, p.pos), p.pos),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              ),
            ),
            c(
              38,
              Text('${p.rating}',
                  style: numStyle(
                      size: 16,
                      weight: FontWeight.w700,
                      color: ratingColor(p.rating))),
            ),
            SizedBox(width: 58, child: _bar(s.fitnessPct(p.id), C.green)),
            SizedBox(width: 58, child: _bar(s.moralePct(p.id), C.accentSoft)),
          ],
        ),
      ),
    );
  }

  Widget _bar(int pct, Color col) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (pct.clamp(0, 100)) / 100,
              minHeight: 6,
              backgroundColor: C.surface2,
              valueColor: AlwaysStoppedAnimation(col),
            ),
          ),
          const SizedBox(height: 1),
          Text('$pct%',
              style: numStyle(
                  size: 15, weight: FontWeight.w400, color: C.muted)),
        ],
      ),
    );
  }

  // --------------------------------------------------------------- picker

  Future<void> _pick(BuildContext context, Slot slot) async {
    final s = AppState.I;
    final club = s.club!;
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
      builder: (ctx) {
        // Only the line this slot plays in: a forward slot offers forwards,
        // nothing else. The whole squad never appears here.
        final pool = club.ofGroup(slot.group);
        return SafeArea(
          child: SizedBox(
            height: R.sheetMaxHeight(context),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Text(S.t(slot.labelAr, slot.labelEn),
                          style: ts(size: 18, weight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Text(S.t('${arPlayer(pool.length)} متاح',
                              '${pool.length} available'),
                          style:
                              ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(S.t('إلغاء', 'Cancel'),
                            style: ts(
                                size: 15,
                                weight: FontWeight.w600,
                                color: C.accentSoft)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: ListView.builder(
                    itemCount: pool.length,
                    itemBuilder: (c, i) {
                      final p = pool[i];
                      final fits = p.grp == slot.group;
                      return InkWell(
                        onTap: () {
                          s.setSlot(slot.key, p.id);
                          Navigator.of(ctx).pop();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          child: Row(
                            children: [
                              PlayerAvatar(player: p, size: 32),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(takeChars(s.arabic ? p.ar : p.en, 18),
                                        style: ts(
                                            size: 16, weight: FontWeight.w600)),
                                    Text(
                                      S.t(
                                        '${posNameAr(p.posAr, p.pos)} · ${p.age} سنة · لياقة ${s.fitnessPct(p.id)}٪',
                                        '${p.pos} · ${p.age} · fit ${s.fitnessPct(p.id)}%',
                                      ),
                                      style: ts(
                                          size: 15,
                                          weight: FontWeight.w400,
                                          color: C.muted),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                fits
                                    ? S.t('مركزه صح', 'Fits')
                                    : S.t('مش مركزه', 'Out'),
                                style: ts(
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: fits ? C.green : C.muted,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text('${p.rating}',
                                  style: numStyle(
                                      size: 16,
                                      weight: FontWeight.w700,
                                      color: ratingColor(p.rating))),
                            ],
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
      },
    );
  }
}

class _Pitch extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(16),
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
      ..color = const Color(0x8CFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    canvas.drawRect(
      Rect.fromLTWH(6, 6, size.width - 12, size.height - 12),
      line,
    );
    canvas.drawLine(
      Offset(6, size.height / 2),
      Offset(size.width - 6, size.height / 2),
      line,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.13,
      line,
    );
    final boxW = size.width * 0.56;
    final boxH = size.height * 0.15;
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, 6, boxW, boxH),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
          (size.width - boxW) / 2, size.height - 6 - boxH, boxW, boxH),
      line,
    );
    final gW = size.width * 0.3;
    final gH = size.height * 0.06;
    canvas.drawRect(Rect.fromLTWH((size.width - gW) / 2, 6, gW, gH), line);
    canvas.drawRect(
      Rect.fromLTWH((size.width - gW) / 2, size.height - 6 - gH, gW, gH),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
