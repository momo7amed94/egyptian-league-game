import 'package:flutter/material.dart';
import '../../core/theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(context, club),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 5, child: _pitchPane(context, club)),
                    Expanded(flex: 6, child: _tablePane(context, club)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- header

  Widget _header(BuildContext context, Club club) {
    final s = AppState.I;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, size: 20, color: C.cream),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          ClubBadge(club: club, size: 30),
          const SizedBox(width: 8),
          Text(club.name(s.arabic),
              style: ts(size: 17, weight: FontWeight.w700)),
          const SizedBox(width: 10),
          Text(
            S.t('${club.players.length} لاعب · التشكيل ${s.formationCode}',
                '${club.players.length} players · ${s.formationCode}'),
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: C.surface2,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: C.line),
            ),
            child: Text(
              S.t('${s.startingXI.length}/11', '${s.startingXI.length}/11'),
              style: numStyle(
                size: 15,
                weight: FontWeight.w700,
                color: s.startingXI.length < 11 ? C.accentSoft : C.green,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- pitch

  Widget _pitchPane(BuildContext context, Club club) {
    final s = AppState.I;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 6, 12),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (ctx, box) => AspectRatio(
                aspectRatio: 0.72,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: C.accentDeep, width: 2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned.fill(child: CustomPaint(painter: _Pitch())),
                      for (final slot in s.slots) _slotCard(context, slot),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 150, child: _bench(context, club)),
        ],
      ),
    );
  }

  Widget _slotCard(BuildContext context, Slot slot) {
    final s = AppState.I;
    final p = s.playerIn(slot.key);
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      bottom: 0,
      child: Align(
        alignment: Alignment(slot.x * 2 - 1, slot.y * 2 - 1),
        child: GestureDetector(
          onTap: () => _pick(context, slot),
          child: Container(
            width: 74,
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
            decoration: BoxDecoration(
              color: C.bg.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: p == null ? C.accentSoft : ratingColor(p.rating),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p == null)
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: C.surface2,
                    ),
                    child: const Icon(Icons.add, size: 18, color: C.muted),
                  )
                else
                  PlayerAvatar(player: p, size: 38),
                const SizedBox(height: 3),
                Text(
                  p == null ? S.t('فاضي', 'Empty') : takeChars(s.arabic ? p.ar : p.en, 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w700, height: 1.05),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      S.t(slot.labelAr, slot.labelEn),
                      style: ts(
                          size: 15, weight: FontWeight.w400, color: C.muted),
                    ),
                    if (p != null) ...[
                      const SizedBox(width: 3),
                      Text('${p.rating}',
                          style: numStyle(
                              size: 15,
                              weight: FontWeight.w700,
                              color: ratingColor(p.rating))),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bench(BuildContext context, Club club) {
    final s = AppState.I;
    final bench = s.benchPlayersFor(club);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(S.t('البنش', 'Bench'),
                style: ts(size: 16, weight: FontWeight.w700)),
            const Spacer(),
            Text('${bench.length}/7',
                style: numStyle(size: 15, weight: FontWeight.w700, color: C.muted)),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView(
            children: [
              for (final p in bench)
                InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => PlayerScreen(player: p)),
                  ),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: C.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: C.line),
                    ),
                    child: Row(
                      children: [
                        PlayerAvatar(player: p, size: 28),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                takeChars(s.arabic ? p.ar : p.en, 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ts(size: 15, weight: FontWeight.w600),
                              ),
                              Text(
                                S.t(p.posAr, p.pos),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w400,
                                    color: C.muted),
                              ),
                            ],
                          ),
                        ),
                        Text('${p.rating}',
                            style: numStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: ratingColor(p.rating))),
                      ],
                    ),
                  ),
                ),
              for (var i = bench.length; i < 7; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: C.surface.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: C.accentSoft.withValues(alpha: 0.35)),
                  ),
                  child: Center(
                    child: Text(S.t('فاضي', 'Empty'),
                        style: ts(
                            size: 15,
                            weight: FontWeight.w400,
                            color: C.muted)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------- table

  Widget _tablePane(BuildContext context, Club club) {
    final s = AppState.I;
    final rows = club.players
        .where((p) => _group == 'ALL' || p.grp == _group)
        .toList()
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 12, 12),
      child: Container(
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.cardBorder),
        ),
        child: Column(
          children: [
            _filters(),
            _columns(),
            const Divider(height: 1, color: C.rowDivider),
            Expanded(
              child: ListView.builder(
                itemCount: rows.length,
                itemBuilder: (ctx, i) => _playerRow(context, rows[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filters() {
    const groups = ['ALL', 'GK', 'DEF', 'MID', 'FWD'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Row(
        children: [
          for (final g in groups)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Material(
                color: _group == g ? C.accent.withValues(alpha: 0.2) : C.surface2,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => setState(() => _group = g),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
        ],
      ),
    );
  }

  Widget _columns() {
    TextStyle h() => ts(size: 15, weight: FontWeight.w400, color: C.faint);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Row(
        children: [
          Expanded(child: Text(S.t('اللاعب', 'Player'), style: h())),
          SizedBox(width: 42, child: Text(S.t('سن', 'Age'), style: h(), textAlign: TextAlign.center)),
          SizedBox(width: 74, child: Text(S.t('مركز', 'Pos'), style: h(), textAlign: TextAlign.center)),
          SizedBox(width: 44, child: Text(S.t('تقييم', 'Rating'), style: h(), textAlign: TextAlign.center)),
          SizedBox(width: 70, child: Text(S.t('لياقة', 'Fit'), style: h(), textAlign: TextAlign.center)),
          SizedBox(width: 70, child: Text(S.t('مزاج', 'Morale'), style: h(), textAlign: TextAlign.center)),
        ],
      ),
    );
  }

  Widget _playerRow(BuildContext context, Player p) {
    final s = AppState.I;
    final starts = s.startingXI.any((e) => e.id == p.id);
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PlayerScreen(player: p)),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
        decoration: BoxDecoration(
          color: starts ? C.accentDeep.withValues(alpha: 0.45) : null,
          border: Border(bottom: BorderSide(color: C.rowDivider)),
        ),
        child: Row(
          children: [
            PlayerAvatar(player: p, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                takeChars(s.arabic ? p.ar : p.en, 18),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 16, weight: FontWeight.w600),
              ),
            ),
            SizedBox(
              width: 42,
              child: Text('${p.age ?? '—'}',
                  textAlign: TextAlign.center,
                  style: numStyle(
                      size: 15, weight: FontWeight.w400, color: C.muted)),
            ),
            SizedBox(
              width: 74,
              child: Text(
                S.t(p.posAr, p.pos),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              ),
            ),
            SizedBox(
              width: 44,
              child: Text('${p.rating}',
                  textAlign: TextAlign.center,
                  style: numStyle(
                    size: 16,
                    weight: FontWeight.w700,
                    color: ratingColor(p.rating),
                  )),
            ),
            SizedBox(width: 70, child: _bar(s.fitnessPct(p.id), C.green)),
            SizedBox(width: 70, child: _bar(s.moralePct(p.id), C.accentSoft)),
          ],
        ),
      ),
    );
  }

  Widget _bar(int pct, Color col) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (pct.clamp(0, 100)) / 100,
              minHeight: 7,
              backgroundColor: C.surface2,
              valueColor: AlwaysStoppedAnimation(col),
            ),
          ),
          const SizedBox(height: 2),
          Text('$pct%',
              style: numStyle(size: 15, weight: FontWeight.w400, color: C.muted)),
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
      backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final pool = club.players.toList()
          ..sort((a, b) {
            final fa = a.grp == slot.group ? 0 : 1;
            final fb = b.grp == slot.group ? 0 : 1;
            if (fa != fb) return fa.compareTo(fb);
            return (b.rating ?? 0).compareTo(a.rating ?? 0);
          });
        return SafeArea(
          child: SizedBox(
            height: 320,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Text(S.t(slot.labelAr, slot.labelEn),
                          style: ts(size: 18, weight: FontWeight.w700)),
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
                                        '${p.posAr} · ${p.age} سنة · لياقة ${s.fitnessPct(p.id)}٪',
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
                                fits ? S.t('مركزه صح', 'Fits') : S.t('مش مركزه', 'Out'),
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
    final grass = Paint()..color = const Color(0xFF1E4A2A);
    canvas.drawRect(Offset.zero & size, grass);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRect(Rect.fromLTWH(6, 6, size.width - 12, size.height - 12), line);
    canvas.drawLine(Offset(6, size.height / 2),
        Offset(size.width - 6, size.height / 2), line);
    canvas.drawCircle(
        Offset(size.width / 2, size.height / 2), size.width * 0.14, line);
    final boxW = size.width * 0.5;
    final boxH = size.height * 0.14;
    canvas.drawRect(
        Rect.fromLTWH((size.width - boxW) / 2, 6, boxW, boxH), line);
    canvas.drawRect(
        Rect.fromLTWH((size.width - boxW) / 2, size.height - boxH - 6, boxW, boxH),
        line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
