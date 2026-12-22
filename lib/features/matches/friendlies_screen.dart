import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// الوديات: قائمة خصوم الدوري، سعر المباراة، وزرار التحدي. مفيش كلام شرح.
class FriendliesScreen extends StatefulWidget {
  const FriendliesScreen({super.key});

  @override
  State<FriendliesScreen> createState() => _FriendliesScreenState();
}

class _FriendliesScreenState extends State<FriendliesScreen> {
  final _list = ScrollController();

  @override
  void dispose() {
    _list.dispose();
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
          child: Column(
            children: [
              _topBar(context, club),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: _opponents(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, Club club) {
    final s = AppState.I;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: C.surface.withValues(alpha: 0.6),
        border: Border(bottom: BorderSide(color: C.cardBorder)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.arrow_forward, size: 20, color: C.cream),
            ),
          ),
          const SizedBox(width: 8),
          ClubBadge(club: club, size: 30),
          const SizedBox(width: 8),
          Text(
            S.t('الوديات', 'Friendlies'),
            style: ts(size: 17, weight: FontWeight.w700),
          ),
          const Spacer(),
          Text(
            S.t(
              '${s.friendlyOpponents.length} خصم متاح',
              '${s.friendlyOpponents.length} open',
            ),
            style: numStyle(size: 15, weight: FontWeight.w400, color: C.faint),
          ),
        ],
      ),
    );
  }

  Widget _opponents(BuildContext context) {
    final s = AppState.I;
    final list = s.friendlyOpponents;
    return Container(
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 6),
            child: Row(
              children: [
                Text(
                  S.t('اختار خصم', 'Pick an opponent'),
                  style: ts(size: 16, weight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  '10,000',
                  style: numStyle(
                    size: 15,
                    weight: FontWeight.w700,
                    color: C.accentSoft,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: C.rowDivider),
          Expanded(
            child: Scrollbar(
              controller: _list,
              thumbVisibility: true,
              thickness: 3,
              child: ListView.separated(
                controller: _list,
                padding: EdgeInsets.zero,
                itemCount: list.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: C.rowDivider),
                itemBuilder: (c, i) => _row(context, list[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, Club opponent) {
    final s = AppState.I;
    final played = s.friendlyPlayedToday(opponent.id);
    final canPlay = !played; // المحفظة واحدة: الزرار شغال، والفلوس مش كفاية رسالة
    final score = played ? _scoreAgainst(opponent.id) : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
      child: Row(
        children: [
          ClubBadge(club: opponent, size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              opponent.name(s.arabic),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 16, weight: FontWeight.w600),
            ),
          ),
          if (opponent.rating != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Text(
                opponent.rating!.toStringAsFixed(1),
                style: numStyle(
                  size: 15,
                  weight: FontWeight.w700,
                  color: ratingColor(opponent.rating!.round()),
                ),
              ),
            ),
          if (score != null)
            Text(
              score,
              style: numStyle(size: 15, weight: FontWeight.w700, color: C.cream),
            )
          else
            Material(
              color: canPlay
                  ? C.accent.withValues(alpha: 0.18)
                  : C.surface2.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(9),
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: canPlay ? () => _play(context, opponent) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: canPlay ? C.accent : C.line),
                  ),
                  child: Text(
                    S.t('تحدي', 'Play'),
                    style: ts(
                      size: 15,
                      weight: FontWeight.w700,
                      color: canPlay ? C.accentSoft : C.faint,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String? _scoreAgainst(int clubId) {
    final s = AppState.I;
    for (final e in s.friendlyLog) {
      final p = e.split('|');
      if (p.length < 4) continue;
      if (p[0] == 'r${s.currentRound}' && p[1] == '$clubId') {
        return '${p[2]} - ${p[3]}';
      }
    }
    return null;
  }

  Future<void> _play(BuildContext context, Club opponent) async {
    final s = AppState.I;
    if (s.budget < AppState.friendlyPrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: C.surface2,
          content: Text(S.t('الفلوس مش كفاية', 'Not enough money'),
              style: ts(size: 15, weight: FontWeight.w700, color: C.cream)),
        ),
      );
      return;
    }
    final res = s.playFriendly(opponent.id);
    if (res == null) return;
    setState(() {});
    if (!context.mounted) return;
    final mine = res.homeId == s.club!.id ? res.homeGoals : res.awayGoals;
    final theirs = res.homeId == s.club!.id ? res.awayGoals : res.homeGoals;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: C.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClubBadge(club: s.club!, size: 34),
                  const SizedBox(width: 12),
                  Text(
                    '$mine - $theirs',
                    style: numStyle(size: 26, weight: FontWeight.w700),
                  ),
                  const SizedBox(width: 12),
                  ClubBadge(club: opponent, size: 34),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                opponent.name(s.arabic),
                style: ts(size: 16, weight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  S.t('تمام', 'Done'),
                  style: ts(
                    size: 15,
                    weight: FontWeight.w700,
                    color: C.accentSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
