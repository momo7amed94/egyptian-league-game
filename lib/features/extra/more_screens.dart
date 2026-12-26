import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../team/player_screen.dart';

/// 08 — transfers
class TransfersScreen extends StatefulWidget {
  const TransfersScreen({super.key});
  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  bool _market = true;

  @override
  void initState() {
    super.initState();
    // The list and the money are the server's.
    AppState.I.syncServerMarket();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    s.ensureMarket();
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) {
              final squad = [...club.players]
                ..sort((a, b) => s.ratingOf(b).compareTo(s.ratingOf(a)));
              return Column(
                children: [
                  ScreenHeader(
                    trailing: const LangToggle(),
                    title: S.t('الانتقالات', 'Transfers'),
                    subtitle: S.t(
                      '${egp(s.budget)} في الخزينة',
                      '${egp(s.budget)} in the bank',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Row(
                      children: [
                        _tab(S.t('السوق', 'Market'), _market, () {
                          setState(() => _market = true);
                        }),
                        const SizedBox(width: 8),
                        _tab(
                          S.t(
                            'قايمتي (${s.myAsks.length}/4)',
                            'My list (${s.myAsks.length}/4)',
                          ),
                          !_market,
                          () {
                            setState(() => _market = false);
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _market
                        ? _marketList(context, s)
                        : _myList(context, s, squad),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, bool on, VoidCallback onTap) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: on ? C.selected : C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: on ? C.accent : C.line),
      ),
      child: Text(
        label,
        style: ts(
          size: 16,
          weight: on ? FontWeight.w700 : FontWeight.w400,
          color: on ? C.accentSoft : C.muted,
        ),
      ),
    ),
  );

  Widget _marketList(BuildContext context, AppState s) {
    final items = s.market
        .map((l) => (l, s.playerById(l.playerId)))
        .where((e) => e.$2 != null)
        .toList();
    if (items.isEmpty) {
      return Center(
        child: Text(
          S.t('السوق فاضي دلوقتي', 'The market is empty right now'),
          style: ts(size: 16, weight: FontWeight.w400, color: C.muted),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final l = items[i].$1;
        final p = items[i].$2!;
        final from = s.clubById(l.clubId);
        final value = s.marketValue(p);
        final extra = value == 0 ? 0 : ((l.price / value - 1) * 100).round();
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => PlayerScreen(player: p))),
          child: CardBox(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                PlayerAvatar(player: p, size: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (s.arabic ? p.ar : p.en),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(size: 16, weight: FontWeight.w700),
                      ),
                      Row(
                        children: [
                          if (l.clubId != -2 && from != null) ...[
                            ClubBadge(club: from, size: 14),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              '${l.clubId == -2 ? S.t('دوري أجنبي', 'Foreign league') : (from?.name(s.arabic) ?? '')} · ${p.posAr} · ${s.ratingOf(p)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(
                                size: 15,
                                weight: FontWeight.w400,
                                color: C.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        S.t('السعر ${egp(l.price)}', '${egp(l.price)}'),
                        style: ts(
                          size: 15,
                          weight: FontWeight.w600,
                          color: C.accentSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _offer(context, s, l),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: s.budget >= l.price ? C.selected : C.surface2,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: s.budget >= l.price ? C.accent : C.line,
                      ),
                    ),
                    child: Text(
                      S.t('قدّم عرض', 'Offer'),
                      style: ts(
                        size: 15,
                        weight: FontWeight.w700,
                        color: s.budget >= l.price ? C.accentSoft : C.muted,
                      ),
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

  Future<void> _offer(BuildContext context, AppState s, Listing l) async {
    final res = await s.requestBuy(l);
    final msg = switch (res) {
      'DONE' => S.t(
        'النادي قبل العرض — اللاعب في فريقك',
        'Offer accepted — the player is yours',
      ),
      'ASKED' => S.t(
        'طلبك راح للسيرفر — هيتم لما يتحسم',
        'Your request is with the server and settles there',
      ),
      'FAILED' => S.t(
        'الطلب مابعتش، جرّب تاني',
        'The request did not go through',
      ),
      'REJECT' => S.t('النادي رفض العرض', 'The club turned the offer down'),
      'MONEY' => S.t('الرصيد مش كفاية', 'Not enough money'),
      'FULL' => S.t('القايمة مليانة', 'Your squad is full'),
      _ => S.t('اللاعب مش موجود', 'That player is gone'),
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: C.surface2));
  }

  Widget _myList(BuildContext context, AppState s, List<Player> squad) {
    final listed = squad.where((p) => s.myAsks.containsKey(p.id)).toList();
    final rest = squad.where((p) => !s.myAsks.containsKey(p.id)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (s.lastSaleNote != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CardBox(
              child: Text(
                S.t(
                  'آخر بيع: ${s.lastSaleNote!.split('|')[0]}',
                  'Last sale: ${s.lastSaleNote!.split('|')[1]}',
                ),
                style: ts(size: 15, weight: FontWeight.w600, color: C.green),
              ),
            ),
          ),
        Text(
          S.t('على القايمة', 'On the list'),
          style: ts(size: 18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (listed.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              S.t(
                'مفيش حد على القايمة. اللاعب بيستنى مشتري، مش بيتباع بضغطة.',
                'Nobody listed. A listed player waits for a buyer.',
              ),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
            ),
          ),
        for (final p in listed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  PlayerAvatar(player: p, size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (s.arabic ? p.ar : p.en),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(size: 16, weight: FontWeight.w700),
                        ),
                        Text(
                          S.t(
                            'سعر الطلب ${egp(s.myAsks[p.id])}',
                            'Asking ${egp(s.myAsks[p.id])}',
                          ),
                          style: ts(
                            size: 15,
                            weight: FontWeight.w600,
                            color: C.accentSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => s.unlist(p.id),
                    child: Text(
                      S.t('شيل', 'Remove'),
                      style: ts(
                        size: 15,
                        weight: FontWeight.w600,
                        color: C.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          S.t('الفريق', 'Squad'),
          style: ts(size: 18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (final p in rest)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CardBox(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  PlayerAvatar(player: p, size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (s.arabic ? p.ar : p.en),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(size: 16, weight: FontWeight.w700),
                        ),
                        Text(
                          '${p.posAr} · ${s.ratingOf(p)} · ${egp(s.marketValue(p))}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(
                            size: 15,
                            weight: FontWeight.w400,
                            color: C.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _askPrice(context, s, p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: C.surface2,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: C.line),
                      ),
                      child: Text(
                        S.t('حط للبيع', 'List'),
                        style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: C.cream,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _askPrice(BuildContext context, AppState s, Player p) {
    final value = s.marketValue(p);
    var price = s.askPriceFor(p);
    final min = (value * AppState.minAsk).round();
    final max = (value * AppState.maxAsk).round();
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: C.surface,
          title: Text(
            S.t('سعر الطلب', 'Asking price'),
            style: ts(size: 18, weight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (s.arabic ? p.ar : p.en),
                style: ts(size: 16, weight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                S.t(
                  'القيمة ${egp(value)} · مسموح من ${egp(min)} لـ ${egp(max)}',
                  'Value ${egp(value)} · allowed ${egp(min)} to ${egp(max)}',
                ),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              ),
              const SizedBox(height: 10),
              Text(
                egp(price),
                style: numStyle(
                  size: 22,
                  weight: FontWeight.w700,
                  color: C.accentSoft,
                ),
              ),
              Slider(
                value: price.clamp(min, max).toDouble(),
                min: min.toDouble(),
                max: max.toDouble(),
                activeColor: C.accent,
                onChanged: (v) => setLocal(() => price = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                S.t('إلغاء', 'Cancel'),
                style: ts(size: 15, weight: FontWeight.w600, color: C.muted),
              ),
            ),
            TextButton(
              onPressed: () {
                final err = s.listForSale(p, price);
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(switch (err) {
                      'MIN_SQUAD' => S.t(
                        'الفريق هيبقى أقل من 13 لاعب',
                        'That leaves you under 13 players',
                      ),
                      'MIN_GK' => S.t(
                        'لازم حارسين على الأقل',
                        'Keep at least 2 keepers',
                      ),
                      'MIN_DEF' => S.t(
                        'لازم 4 دفاع على الأقل',
                        'Keep at least 4 defenders',
                      ),
                      'MIN_MID' => S.t(
                        'لازم 4 وسط على الأقل',
                        'Keep at least 4 midfielders',
                      ),
                      'MIN_FWD' => S.t(
                        'لازم 3 مهاجمين على الأقل',
                        'Keep at least 3 forwards',
                      ),
                      'LIMIT' => S.t(
                        '4 لاعبين بس على القايمة',
                        'Four players max on the list',
                      ),
                      'ALREADY' => S.t(
                        'اللاعب على القايمة خلاص',
                        'He is already listed',
                      ),
                      _ => S.t('اللاعب اتحط على القايمة', 'Player listed'),
                    }),
                    backgroundColor: C.surface2,
                  ),
                );
              },
              child: Text(
                S.t('حط للبيع', 'List'),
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
    );
  }
}

class DevelopmentScreen extends StatefulWidget {
  const DevelopmentScreen({super.key});
  @override
  State<DevelopmentScreen> createState() => _DevelopmentScreenState();
}

class _DevelopmentScreenState extends State<DevelopmentScreen> {
  Player? _picked;
  String _attr = '';

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    final squad = [...?club?.players]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final attrs = [
      (S.t('تسديد', 'Shooting'), 'shot'),
      (S.t('تمرير', 'Passing'), 'pass'),
      (S.t('سرعة', 'Pace'), 'pace'),
      (S.t('دفاع', 'Defending'), 'def'),
    ];
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('تطوير اللاعب', 'Player development'),
                subtitle: S.t(
                  'نقاط التطوير: ${s.devPoints}',
                  'Development points: ${s.devPoints}',
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.t('اختار اللاعب', 'Pick a player'),
                            style: ts(size: 17, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          for (final p in squad)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => setState(() {
                                _picked = p;
                                _attr = '';
                              }),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _picked?.id == p.id
                                      ? C.selected
                                      : C.surface2,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _picked?.id == p.id
                                        ? C.accent
                                        : C.line,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.arabic ? p.ar : p.en,
                                        maxLines: 2,
                                        style: ts(
                                          size: 15,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${p.rating ?? ''}',
                                      style: numStyle(
                                        size: 15,
                                        weight: FontWeight.w700,
                                        color: C.accentSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            S.t('نقاط التطوير', 'Development points'),
                            style: ts(size: 17, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                S.t('المتاحة', 'Available'),
                                style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted,
                                ),
                              ),
                              Text(
                                '${s.devPoints}',
                                style: numStyle(
                                  size: 18,
                                  weight: FontWeight.w700,
                                  color: C.accentSoft,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                S.t('تكلفة الدرجة الجاية', 'Next point costs'),
                                style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted,
                                ),
                              ),
                              Text(
                                '1',
                                style: numStyle(
                                  size: 18,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_picked != null) ...[
                      const SizedBox(height: 14),
                      CardBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.t(
                                'طوّر قدرة واحدة لـ${_picked!.ar}',
                                'Raise one attribute for ${_picked!.ar}',
                              ),
                              style: ts(size: 16, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final a in attrs)
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setState(() => _attr = a.$2),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _attr == a.$2
                                            ? C.selected
                                            : C.surface2,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _attr == a.$2
                                              ? C.accent
                                              : C.line,
                                        ),
                                      ),
                                      child: Text(
                                        a.$1,
                                        style: ts(
                                          size: 15,
                                          weight: FontWeight.w600,
                                          color: _attr == a.$2
                                              ? C.accentSoft
                                              : C.cream,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            GoldButton(
                              label: s.devPoints == 0
                                  ? S.t('مفيش نقاط', 'No points left')
                                  : S.t('طوّر (+1)', 'Develop (+1)'),
                              onTap: () {
                                if (_picked == null) return;
                                final ok = s.spendDevPoint(_picked!);
                                if (!ok) return;
                                setState(() {
                                  _picked = null;
                                  _attr = '';
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: C.surface2,
                                    content: Text(
                                      S.t(
                                        'تم التطوير. النقاط الباقية: ${s.devPoints}',
                                        'Done. Points left: ${s.devPoints}',
                                      ),
                                      style: ts(
                                        size: 15,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 21 — season summary
class SeasonSummaryScreen extends StatelessWidget {
  const SeasonSummaryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    var played = 0;
    var points = 0;
    if (club != null) {
      for (final r in s.table) {
        if (r.clubId == club.id) {
          played = r.played;
          points = r.points;
          break;
        }
      }
    }
    final place = club == null ? null : s.rankOf(club.id);
    // Money: nothing is held back while an offer is open, so the whole
    // balance is what can be spent.
    final available = s.budget;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('ملخص الموسم', 'Season summary'),
                subtitle: S.t('موسم 2026/2027', 'Season 2026/2027'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    if (played == 0)
                      CardBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.t(
                                'الموسم لسه ما بدأش',
                                'The season has not started',
                              ),
                              style: ts(size: 20, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    if (played == 0) const SizedBox(height: 14),
                    CardBox(
                      child: Row(
                        children: [
                          ClubBadge(club: club, size: 40),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                club?.name(s.arabic) ?? '—',
                                style: ts(size: 17, weight: FontWeight.w700),
                              ),
                              Text(
                                S.t('موسمك', 'Your season'),
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w400,
                                    color: C.muted),
                              ),
                            ],
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Row(
                              children: [
                                _stat(S.t('ماتشات ملعوبة', 'Played'), '$played'),
                                _stat(S.t('نقاط', 'Points'), '$points'),
                                _stat(S.t('مركز', 'Position'),
                                    place == null ? '—' : '\u2066$place\u2069'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: CardBox(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  S.t('حد الانتقالات', 'Transfer limit'),
                                  style: ts(size: 17, weight: FontWeight.w700),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '\u2066${AppState.maxAsks}\u2069',
                                      style: numStyle(
                                          size: 24,
                                          weight: FontWeight.w800,
                                          color: C.accentSoft),
                                    ),
                                    const SizedBox(width: 6),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 3),
                                      child: Text(
                                        S.t('انتقالات', 'transfers'),
                                        style: ts(
                                            size: 15,
                                            weight: FontWeight.w600,
                                            color: C.muted),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  S.t(
                                    'أقصى عدد انتقالات في الجولة',
                                    'Most transfers in a round',
                                  ),
                                  maxLines: 2,
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CardBox(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  S.t('الأموال المتاحة', 'Money available'),
                                  style: ts(size: 17, weight: FontWeight.w700),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  egp(available),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: numStyle(
                                      size: 24,
                                      weight: FontWeight.w800,
                                      color: C.accentSoft),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  S.t(
                                    'الرصيد كله، من غير أي حجز',
                                    'The whole balance, nothing held back',
                                  ),
                                  maxLines: 2,
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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

  /// One figure of the season: the number first, its label under it, so the
  /// strip fills the card at every width.
  Widget _stat(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(value,
                maxLines: 1,
                style: numStyle(size: 22, weight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
            ),
          ],
        ),
      );
}
