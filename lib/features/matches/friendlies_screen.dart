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

/// تكلفة الودية ومقدار التطوير لسه مستنيين قرار محمد (٢٢ ديسمبر ١١:٠٠).
/// لحد ما يوصلوا: مفيش لعب، والشاشة بتعرض حالة القاعدة بس.
const bool friendlyNumbersPending = false;

class _FriendliesScreenState extends State<FriendliesScreen> {
  final _list = ScrollController();
  final _side = ScrollController();

  @override
  void dispose() {
    _list.dispose();
    _side.dispose();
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
                      Expanded(flex: 2, child: _opponents(context)),
                      const SizedBox(width: 10),
                      Expanded(flex: 1, child: _results(context)),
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
          Text(
            S.t('الوديات', 'Friendlies'),
            style: ts(size: 17, weight: FontWeight.w700),
          ),
          const Spacer(),
          Text(
            S.t(
              '${s.friendlyOpponents.length} خصم متاح · ناديك وخصم الجولة مستبعدين',
              '${s.friendlyOpponents.length} open · own club and round opponent excluded',
            ),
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
                Text(
                  S.t('اختار خصم', 'Pick an opponent'),
                  style: ts(size: 16, weight: FontWeight.w700),
                ),
                const Spacer(),
                if (!lineupReady)
                  Text(
                    S.t(
                      'التشكيلة ناقصة ${11 - s.startingXI.length}',
                      '${11 - s.startingXI.length} short',
                    ),
                    style: ts(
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
                itemCount: opponents.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: C.rowDivider),
                itemBuilder: (ctx, i) =>
                    _row(context, opponents[i], lineupReady),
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
    final canPlay =
        !friendlyNumbersPending &&
        lineupReady &&
        !played &&
        s.friendliesLeft > 0;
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
                  color: ratingColor(opponent.rating!.round()),
                ),
              ),
            ),
          if (score != null)
            Text(
              score,
              style: numStyle(
                size: 15,
                weight: FontWeight.w700,
                color: C.muted,
              ),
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
              Text(
                S.t('ودية · خلصت', 'Friendly · full time'),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              ),
              const SizedBox(height: 10),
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
              const SizedBox(height: 10),
              Text(
                opponent.name(s.arabic),
                style: ts(size: 16, weight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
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

  List<Club> _closest(AppState s) {
    final mine = s.club?.rating ?? 0;
    final list = [...s.friendlyOpponents]
      ..sort(
        (a, b) => ((a.rating ?? 0) - mine).abs().compareTo(
          ((b.rating ?? 0) - mine).abs(),
        ),
      );
    return list.take(6).toList();
  }

  String _byRating(List<Club> clubs, {required bool top}) {
    final s = AppState.I;
    final sorted = [...clubs]
      ..sort((a, b) => (a.rating ?? 0).compareTo(b.rating ?? 0));
    final c = top ? sorted.last : sorted.first;
    final r = c.rating == null ? '' : ' · ${c.rating!.toStringAsFixed(1)}';
    return '${c.name(s.arabic)}$r';
  }

  Widget _fact(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: C.accentSoft),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: ts(size: 15, weight: FontWeight.w400, color: C.cream),
          ),
        ),
      ],
    ),
  );

  Widget _results(BuildContext context) {
    final s = AppState.I;
    final today = s.friendlyLog
        .where((e) => e.split('|').first == s.todayKey)
        .toList();
    final earlier = s.friendlyLog
        .where((e) => e.split('|').first != s.todayKey)
        .take(5)
        .toList();

    Widget row(String entry, {bool withDay = false}) {
      final p = entry.split('|');
      final opp = s.clubById(int.tryParse(p[1]) ?? -1);
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
        child: Row(
          children: [
            if (opp != null) ClubBadge(club: opp, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                opp?.name(s.arabic) ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(size: 15, weight: FontWeight.w600),
              ),
            ),
            if (withDay)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Text(
                  p[0],
                  style: numStyle(
                    size: 15,
                    weight: FontWeight.w400,
                    color: C.faint,
                  ),
                ),
              ),
            Text(
              '${p[2]} - ${p[3]}',
              style: numStyle(
                size: 15,
                weight: FontWeight.w700,
                color: C.cream,
              ),
            ),
          ],
        ),
      );
    }

    Widget card(Widget child) => Container(
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );

    final closest = _closest(s);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 3,
          child: card(
            Stack(
              children: [
                Positioned.fill(
                  child: Scrollbar(
                    controller: _side,
                    thumbVisibility: true,
                    thickness: 3,
                    child: SingleChildScrollView(
                      controller: _side,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 9, 12, 6),
                            child: Text(
                              S.t('وديات الجولة', "This round's friendlies"),
                              style: ts(size: 16, weight: FontWeight.w700),
                            ),
                          ),
                          const Divider(height: 1, color: C.rowDivider),
                          if (today.isEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                              child: Text(
                                S.t(
                                  'مفيش وديات في الجولة دي',
                                  'No friendlies this round yet',
                                ),
                                style: ts(
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: C.muted,
                                ),
                              ),
                            )
                          else
                            for (final e in today) row(e),
                          const SizedBox(height: 8),
                          const Divider(height: 1, color: C.rowDivider),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (s.myFixture != null)
                                  _fact(
                                    Icons.block_outlined,
                                    S.t(
                                      'خصم الجولة متاح تاني الجولة الجاية',
                                      "The round's opponent is out",
                                    ),
                                  ),
                                _fact(
                                  Icons.verified_user_outlined,
                                  S.t(
                                    'بلا مخاطر: مفيش إصابات ولا كروت ولا نقاط',
                                    'No risk: no injuries, no cards, no points',
                                  ),
                                ),
                                _fact(
                                  Icons.trending_up,
                                  S.t(
                                    'بتطوّر ٤ أو ٥ لاعبين من التشكيلة',
                                    'Develops 4 or 5 squad players',
                                  ),
                                ),
                                _fact(
                                  Icons.payments_outlined,
                                  S.t(
                                    '10,000 عملة لكل ودية',
                                    '10,000 coins a friendly',
                                  ),
                                ),
                                _fact(
                                  Icons.trending_down,
                                  S.t(
                                    'العائد بيقل مع كل ودية في نفس الجولة',
                                    'The return drops with each friendly in a round',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 26,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(16),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [C.surface.withValues(alpha: 0), C.surface],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 2,
          child: card(
            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (closest.isNotEmpty) ...[
                      Text(
                        S.t('خصوم قريبين من قوتك', 'Closest to your rating'),
                        style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: C.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final c in closest)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              ClubBadge(club: c, size: 20),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  c.name(s.arabic),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ts(size: 15, weight: FontWeight.w600),
                                ),
                              ),
                              Text(
                                c.rating?.toStringAsFixed(1) ?? '',
                                style: numStyle(
                                  size: 15,
                                  weight: FontWeight.w700,
                                  color: ratingColor((c.rating ?? 0).round()),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 2),
                    ],
                    if (s.friendlyOpponents.isNotEmpty) ...[
                      _fact(
                        Icons.insights_outlined,
                        S.t(
                          'متوسط قوة الـ${s.friendlyOpponents.length} خصم المتاحين: '
                              '${(s.friendlyOpponents.fold<double>(0, (a, c) => a + (c.rating ?? 0)) / s.friendlyOpponents.length).toStringAsFixed(1)}',
                          'Average of the ${s.friendlyOpponents.length} open opponents: '
                              '${(s.friendlyOpponents.fold<double>(0, (a, c) => a + (c.rating ?? 0)) / s.friendlyOpponents.length).toStringAsFixed(1)}',
                        ),
                      ),
                      _fact(
                        Icons.trending_up,
                        S.t(
                          'أقوى خصم متاح: ${_byRating(s.friendlyOpponents, top: true)}',
                          'Strongest open: ${_byRating(s.friendlyOpponents, top: true)}',
                        ),
                      ),
                      _fact(
                        Icons.trending_down,
                        S.t(
                          'أضعف خصم متاح: ${_byRating(s.friendlyOpponents, top: false)}',
                          'Weakest open: ${_byRating(s.friendlyOpponents, top: false)}',
                        ),
                      ),
                    ],
                    if (earlier.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        S.t('آخر الوديات', 'Recent friendlies'),
                        style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: C.muted,
                        ),
                      ),
                      for (final e in earlier) row(e, withDay: true),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
