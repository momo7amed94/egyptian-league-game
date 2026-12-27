import 'package:egyptleague/data/positions.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../core/responsive.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'player_screen.dart';

void showPlayerSheet(BuildContext context, Player player, Club club) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: R.sheetMaxHeight(context),
      maxWidth: R.sheetMaxWidth(context),
    ),
    builder: (ctx) => _PlayerSheet(player: player, club: club),
  );
}

void showClubSheet(BuildContext context, Club club) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: R.sheetMaxHeight(context),
      maxWidth: R.sheetMaxWidth(context),
    ),
    builder: (ctx) => _ClubSheet(club: club),
  );
}

class _PlayerSheet extends StatelessWidget {
  final Player player;
  final Club club;
  const _PlayerSheet({required this.player, required this.club});

  @override
  Widget build(BuildContext context) {
    final ar = AppState.I.arabic;
    final col = ratingColor(player.rating);
    return Container(
      decoration: const BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: C.line)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      child: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: C.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Stack(
                children: [
                  PlayerAvatar(player: player, size: 78),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: C.surface2,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: C.line),
                      ),
                      child: Text(
                        player.shirt?.toString() ?? '—',
                        style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(player.ar,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 22, weight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(player.en,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        ClubBadge(club: club, size: 22),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(club.name(ar),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                children: [
                  Text(player.rating?.toString() ?? '—',
                      style: ts(size: 34, weight: FontWeight.w900, color: col)),
                  Text(S.t('التقييم', 'Rating'),
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _cell(S.t('المركز', 'Position'),
                  ar ? posNameAr(player.posAr, player.pos) : player.pos),
              _cell(S.t('السن', 'Age'), ageOf(player.age)),
              _cell(S.t('القيمة', 'Value'), egpShort(AppState.I.marketValue(player))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _cell(S.t('الجنسية', 'Nationality'), player.nat ?? '—'),
              _cell(S.t('الرقم', 'Shirt'), player.shirt?.toString() ?? '—'),
              _cell(S.t('الميلاد', 'Born'), player.dob ?? '—'),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(behavior: HitTestBehavior.opaque, 
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PlayerScreen(player: player)),
              );
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: C.selected,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: C.accent),
              ),
              child: Text(S.t('الملف الكامل', 'Full profile'),
                  style: ts(
                      size: 16, weight: FontWeight.w700, color: C.accentSoft)),
            ),
          ),
          if (player.apps != null || player.goals != null || player.assists != null) ...[
            const SizedBox(height: 18),
            Text(S.t('الموسم 2026/27', 'Season 2026/27'),
                style: ts(size: 17, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(
              children: [
                _cell(S.t('مشاركات', 'Apps'), num0(player.apps)),
                _cell(S.t('أهداف', 'Goals'), num0(player.goals)),
                _cell(S.t('صناعة', 'Assists'), num0(player.assists)),
              ],
            ),
          ],
        ],
      ),
      ),
    );
  }

  Widget _cell(String k, String v) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: C.surface2.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k, style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            const SizedBox(height: 3),
            Text(v,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 16, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _ClubSheet extends StatelessWidget {
  final Club club;
  const _ClubSheet({required this.club});

  @override
  Widget build(BuildContext context) {
    final ar = AppState.I.arabic;
    final top = club.byRating.take(5).toList();
    return Container(
      decoration: const BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: C.line)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      child: SingleChildScrollView(
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
                color: C.line, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(height: 18),
          ClubBadge(club: club, size: 64),
          const SizedBox(height: 10),
          Text(club.name(ar), style: ts(size: 22, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            S.t('${arPlayer(club.players.length)} · متوسط التقييم ${rating1(club.rating)}',
                '${club.players.length} players · avg ${rating1(club.rating)}'),
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
          const SizedBox(height: 16),
          for (final p in top)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  RatingPill(rating: p.rating, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(p.ar,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 16, weight: FontWeight.w600)),
                  ),
                  Text(egpShort(AppState.I.marketValue(p)),
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ],
              ),
            ),
        ],
      ),
      ),
    );
  }
}
