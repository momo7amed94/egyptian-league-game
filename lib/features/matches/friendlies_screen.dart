import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// الماتشات الودية: تجريب التشكيلة والتكتيك قبل الجولة.
/// مجانية، بلا مخاطر، ٣ في اليوم، والخصم من أندية الدوري (مش خصم الجولة).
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
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 16, child: _opponents(context)),
                      const SizedBox(width: 10),
                      Expanded(flex: 9, child: _results(context)),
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
          Text(S.t('الوديات', 'Friendlies'),
              style: ts(size: 17, weight: FontWeight.w700)),
          const SizedBox(width: 10),
          Text(
            S.t('فاضل ${s.friendliesLeft} من ٣ النهاردة',
                '${s.friendliesLeft} of 3 left today'),
            style: numStyle(
              size: 15,
              weight: FontWeight.w700,
              color: s.friendliesLeft == 0 ? C.muted : C.accentSoft,
            ),
          ),
          const Spacer(),
          Text(
            S.t('${s.friendlyOpponents.length} خصم متاح',
                '${s.friendlyOpponents.length} available'),
            style: numStyle(size: 15, weight: FontWeight.w400, color: C.faint),
          ),
        ],
      ),
    );
  }

  Widget _opponents(BuildContext context) {
    final s = AppState.I;
    final opponents = s.friendlyOpponents
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final lineupReady = s.startingXI.length >= 11;

    return Container(
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.cardBorder),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 6),
            child: Row(
              children: [
                Text(S.t('اختار خصم', 'Pick an opponent'),
                    style: ts(size: 16, weight: FontWeight.w700)),
                const Spacer(),
                if (!lineupReady)
                  Text(
                    S.t('التشكيلة ناقصة ${11 - s.startingXI.length}',
                        '${11 - s.startingXI.length} short'),
                    style: ts(
                        size: 15,
                        weight: FontWeight.w700,
                        color: C.accentSoft),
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
                itemCount: opponents.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: C.rowDivider),
                itemBuilder: (ctx, i) => _row(context, opponents[i], lineupReady),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, Club opponent, bool lineupReady) {
    final s = AppState.I;
    final played = s.friendlyPlayedToday(opponent.id);
    final canPlay = lineupReady && !played && s.friendliesLeft > 0;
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
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: Text(
                opponent.rating!.toStringAsFixed(1),
                style: numStyle(
                    size: 15,
                    weight: FontWeight.w700,
                    color: ratingColor(opponent.rating!.round())),
              ),
            ),
          if (score != null)
            Text(score,
                style: numStyle(
                    size: 15, weight: FontWeight.w700, color: C.muted))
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                        color: canPlay ? C.accent : C.line),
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
      if (p[0] == s.todayKey && p[1] == '$clubId') return '${p[2]} - ${p[3]}';
    }
    return null;
  }

  Future<void> _play(BuildContext context, Club opponent) async {
    final s = AppState.I;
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
              Text(S.t('ودية · خلصت', 'Friendly · full time'),
                  style: ts(
                      size: 15, weight: FontWeight.w400, color: C.muted)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClubBadge(club: s.club!, size: 34),
                  const SizedBox(width: 12),
                  Text('$mine - $theirs',
                      style: numStyle(size: 26, weight: FontWeight.w700)),
                  const SizedBox(width: 12),
                  ClubBadge(club: opponent, size: 34),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                opponent.name(s.arabic),
                style: ts(size: 16, weight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(S.t('تمام', 'Done'),
                    style: ts(
                        size: 15,
                        weight: FontWeight.w700,
                        color: C.accentSoft)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    final s = AppState.I;
    final today = s.friendlyLog
        .where((e) => e.split('|').first == s.todayKey)
        .toList();
    final shown = today.isNotEmpty ? today : s.friendlyLog.take(6).toList();
    final showingHistory = today.isEmpty && shown.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 6),
            child: Row(
              children: [
                Text(
                    showingHistory
                        ? S.t('آخر الوديات', 'Recent friendlies')
                        : S.t('وديات النهاردة', "Today's friendlies"),
                    style: ts(size: 16, weight: FontWeight.w700)),
                const Spacer(),
                Text('${today.length}/${AppState.friendliesPerDay}',
                    style: numStyle(
                        size: 15, weight: FontWeight.w700, color: C.muted)),
              ],
            ),
          ),
          const Divider(height: 1, color: C.rowDivider),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(
                      S.t('مفيش وديات النهاردة', 'No friendlies yet today'),
                      style: ts(
                          size: 15, weight: FontWeight.w400, color: C.faint),
                    ),
                  )
                : ListView.separated(
                    itemCount: shown.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: C.rowDivider),
                    itemBuilder: (ctx, i) {
                      final p = shown[i].split('|');
                      final opp = s.clubById(int.tryParse(p[1]) ?? -1);
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        child: Row(
                          children: [
                            if (opp != null) ClubBadge(club: opp, size: 24),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                opp?.name(s.arabic) ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ts(size: 16, weight: FontWeight.w600),
                              ),
                            ),
                            Text('${p[2]} - ${p[3]}',
                                style: numStyle(
                                    size: 16,
                                    weight: FontWeight.w700,
                                    color: C.cream)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
