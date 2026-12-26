import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:egypt_engine/engine.dart';

import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../core/responsive.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// Every number on the table: the ones other clubs sent me and the ones I sent
/// out. A row is one offer; the buttons are the answer it is waiting for.
class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key});

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  String? _filter;

  void _say(String code) {
    final text = switch (code) {
      'SENT' => S.t('العرض اتبعت', 'Offer sent'),
      'DONE' => S.t('تمت الصفقة', 'Deal done'),
      'REJECT' => S.t('النادي رفض العرض', 'The club said no'),
      'MONEY' => S.t('الفلوس مش كفاية', 'Not enough money'),
      'FULL' => S.t('القايمة كاملة', 'Squad is full'),
      'OWN' => S.t('اللاعب بتاعك', 'He is your player'),
      'GONE' => S.t('اللاعب مش موجود', 'Player is gone'),
      'CLOSED' => S.t('العرض اتقفل', 'Offer is closed'),
      'BAD' => S.t('المبلغ مش صح', 'That amount is not valid'),
      'REFUSED' => S.t('مش متاح دلوقتي', 'Not available now'),
      'WITHDRAWN' => S.t('العرض اتسحب', 'Offer withdrawn'),
      _ => S.t('حصلت مشكلة، جرّب تاني', 'Something went wrong, try again'),
    };
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(text, style: ts(size: 15, weight: FontWeight.w600)),
        backgroundColor: const Color(0xFF241338),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ));
  }

  Future<void> _counter(AppState s, Offer o) async {
    final p = s.playerById(o.playerId);
    final value = p == null ? o.amount : s.marketValue(p);
    final start = (o.amount * 1.1).round();
    final ctrl = TextEditingController(text: '$start');
    final amount = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF1A1821),
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: R.sheetMaxHeight(context),
        maxWidth: R.sheetMaxWidth(context),
      ),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.t('عرض مضاد', 'Counter offer'),
                style: ts(size: 18, weight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: numStyle(size: 18, weight: FontWeight.w800),
              decoration: InputDecoration(
                labelText: S.t('المبلغ', 'Amount'),
                hintText: egpShort(value),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(ctx).pop(int.tryParse(ctrl.text) ?? 0),
                style: FilledButton.styleFrom(
                  backgroundColor: C.accent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(S.t('ابعت العرض', 'Send offer'),
                    style: ts(size: 16, weight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (amount == null || amount <= 0) return;
    final code = s.counterOfferWith(o, amount);
    _say(code);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final incoming = s.incomingOffers;
        final mine = [
          for (final o in s.offers)
            if (o.fromClubId == (s.club?.id ?? -1)) o,
        ]..sort((a, b) => b.round.compareTo(a.round));
        final shown = _filter == null
            ? mine
            : mine.where((o) => o.status.name == _filter).toList();
        final reserved = s.reservedMoney;

        // The bar rides with the page: a landscape phone has no height to
        // spare for a header that never moves.
        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  TopBar(
                    current: 'offers',
                    title: S.t('العروض', 'Offers'),
                    subtitle: S.t('${incoming.length} وارد · ${mine.length} صادر',
                        '${incoming.length} in · ${mine.length} out'),
                    money: s.availableMoney,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
              _section(
                icon: Icons.south_west,
                title: S.t('عروض واردة', 'Offers in'),
                count: incoming.length,
                child: incoming.isEmpty
                    ? _empty(S.t(
                        'مفيش عروض على لاعيبتك دلوقتي — أول ما نادي يبعت عرض على لاعب من عندك هيظهر هنا.',
                        'No offers on your players yet — the first club that bids for one of them shows up here.'))
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < incoming.length; i++) ...[
                            if (i > 0)
                              const Divider(height: 10, color: Color(0x22EFE7DA)),
                            _incomingRow(s, ar, incoming[i]),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 10),
              _section(
                icon: Icons.north_east,
                title: S.t('عروض صادرة', 'Offers out'),
                count: mine.length,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (reserved > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(Icons.lock_outline, size: 14, color: C.faint),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                S.t('محجوز من العروض المفتوحة: ${egp(reserved)}',
                                    'Held for open offers: ${egp(reserved)}'),
                                style: ts(
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: C.faint),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _chips(mine),
                    const SizedBox(height: 4),
                    if (shown.isEmpty)
                      _empty(S.t(
                          'لسه مابعتش عروض — افتح لاعب من نادي تاني وابعتله عرض من هناك.',
                          'You sent no offers — open a player at another club and bid from there.'))
                    else
                      for (var i = 0; i < shown.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 10, color: Color(0x22EFE7DA)),
                        _outgoingRow(s, ar, shown[i]),
                      ],
                  ],
                ),
              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required int count,
    required Widget child,
  }) =>
      CardBox(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: C.tabActive,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 17, color: C.cream),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: ts(size: 16, weight: FontWeight.w800)),
                ),
                if (count > 0)
                  Text('$count',
                      style: numStyle(
                          size: 15, weight: FontWeight.w800, color: C.muted)),
              ],
            ),
            const SizedBox(height: 6),
            child,
          ],
        ),
      );

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: Text(text,
              style: ts(size: 15, weight: FontWeight.w600, color: C.muted)),
        ),
      );

  Widget _chips(List<Offer> mine) {
    final items = <(String?, String, int)>[
      (null, S.t('الكل', 'All'), mine.length),
      ('open', S.t('مفتوح', 'Open'),
          mine.where((o) => o.status == OfferStatus.open).length),
      ('accepted', S.t('مقبول', 'Accepted'),
          mine.where((o) => o.status == OfferStatus.accepted).length),
      ('rejected', S.t('مرفوض', 'Rejected'),
          mine.where((o) => o.status == OfferStatus.rejected).length),
      ('withdrawn', S.t('مسحوب', 'Withdrawn'),
          mine.where((o) => o.status == OfferStatus.withdrawn).length),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final it in items)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: GestureDetector(
                onTap: () => setState(() => _filter = it.$1),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _filter == it.$1
                        ? C.accent.withValues(alpha: 0.30)
                        : const Color(0xFF241338),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                        color: _filter == it.$1 ? C.accent : C.cardBorder),
                  ),
                  child: Text('${it.$2} ${it.$3}',
                      style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          color: _filter == it.$1 ? C.cream : C.muted)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _head(AppState s, bool ar, String playerId, int clubId,
      {bool showOwner = true}) {
    final p = s.playerById(playerId);
    final club = s.clubById(clubId);
    return Row(
      children: [
        PlayerAvatar(player: p, size: 34),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(p == null ? '—' : (ar ? p.ar : p.en),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 15, weight: FontWeight.w700)),
              if (showOwner)
                Row(
                  children: [
                    ClubBadge(club: club, size: 14),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(club == null ? '' : club.name(ar),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(
                              size: 15, weight: FontWeight.w500, color: C.faint)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _amount(int value) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.paid_outlined, size: 14, color: C.accentSoft),
          const SizedBox(width: 3),
          Text(egp(value),
              style: numStyle(
                  size: 15, weight: FontWeight.w800, color: C.cream)),
        ],
      );

  Widget _incomingRow(AppState s, bool ar, Offer o) {
    final fromClub = s.clubById(o.fromClubId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _head(s, ar, o.playerId, o.toClubId,
                  showOwner: false)),
              _amount(o.amount),
            ],
          ),
          const SizedBox(height: 2),
          ClubNameLine(
            S.t('من ${fromClub?.name(true) ?? ''}',
                'From ${fromClub?.name(false) ?? ''}'),
            club: fromClub,
            badgeSize: 13,
            style: ts(size: 15, weight: FontWeight.w500, color: C.faint),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _btn(
                  S.t('قبول', 'Accept'),
                  C.green,
                  () => _say(s.acceptOffer(o)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _btn(
                  S.t('رفض', 'Reject'),
                  C.red,
                  () => _say(s.rejectOffer(o)),
                  outlined: true,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _btn(
                  S.t('عرض مضاد', 'Counter'),
                  C.accentSoft,
                  () => _counter(s, o),
                  outlined: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btn(String label, Color tone, VoidCallback onTap,
      {bool outlined = false}) {
    final style = ts(size: 15, weight: FontWeight.w800);
    return SizedBox(
      height: 32,
      child: outlined
          ? OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: BorderSide(color: tone.withValues(alpha: 0.65)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9)),
              ),
              child: Text(label, style: style.copyWith(color: tone)),
            )
          : FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: tone.withValues(alpha: 0.85),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9)),
              ),
              child: Text(label, style: style.copyWith(color: C.surface)),
            ),
    );
  }

  Widget _outgoingRow(AppState s, bool ar, Offer o) {
    final toClub = s.clubById(o.toClubId);
    final status = switch (o.status) {
      OfferStatus.open => (S.t('مفتوح', 'Open'), C.accentSoft),
      OfferStatus.accepted => (S.t('مقبول', 'Accepted'), C.green),
      OfferStatus.rejected => (S.t('مرفوض', 'Rejected'), C.red),
      OfferStatus.withdrawn => (S.t('مسحوب', 'Withdrawn'), C.muted),
      OfferStatus.countered => (S.t('عرض مضاد', 'Countered'), C.accentSoft),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _head(s, ar, o.playerId, o.toClubId, showOwner: false),
                const SizedBox(height: 2),
                Row(
                  children: [
                    ClubBadge(club: toClub, size: 14),
                    const SizedBox(width: 4),
                    Text(toClub == null ? '' : toClub.name(ar),
                        style: ts(
                            size: 15, weight: FontWeight.w500, color: C.faint)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: status.$2.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                            color: status.$2.withValues(alpha: 0.5)),
                      ),
                      child: Text(status.$1,
                          style: ts(
                              size: 15,
                              weight: FontWeight.w700,
                              color: status.$2)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              _amount(o.amount),
              if (o.status == OfferStatus.open)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: SizedBox(
                    height: 28,
                    child: OutlinedButton(
                      onPressed: () => _say(s.withdrawOffer(o)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        side: BorderSide(
                            color: C.red.withValues(alpha: 0.6)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(S.t('سحب', 'Withdraw'),
                          style: ts(
                              size: 15,
                              weight: FontWeight.w700,
                              color: C.red)),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
