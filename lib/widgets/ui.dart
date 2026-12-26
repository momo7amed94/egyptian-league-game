import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/l10n.dart';
import '../core/fmt.dart';
import '../data/app_state.dart';
import 'common.dart';
import 'app_menu.dart';

/// A card with the share of the column it should take.
class UiCard {
  final Widget child;
  final double weight;
  const UiCard(this.child, {this.weight = 1});
}

/// Every scrolling page in the game splits its cards across the width of the
/// window, so a sideways phone shows two full columns instead of one narrow
/// strip, and the last row fades instead of being cut through a line of text.
class CardColumns extends StatelessWidget {
  final List<UiCard> cards;
  final EdgeInsets padding;
  final double gap;
  final int maxColumns;

  /// False when the cards already sit inside a page that scrolls: a scrollable
  /// inside a scrollable has no height to lay itself out in.
  final bool scrolls;

  const CardColumns({
    super.key,
    required this.cards,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 10),
    this.gap = 12,
    this.maxColumns = 3,
    this.scrolls = true,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final usable = box.maxWidth - padding.horizontal + gap;
        final count =
            (usable / 400).floor().clamp(1, maxColumns).clamp(1, cards.length);
        if (count <= 1) {
          return _Column(
              cards: cards, padding: padding, gap: gap, scrolls: scrolls);
        }
        final buckets = List.generate(count, (_) => <UiCard>[]);
        final loads = List<double>.filled(count, 0);
        for (final c in cards) {
          var pick = 0;
          for (var i = 1; i < count; i++) {
            if (loads[i] < loads[pick]) pick = i;
          }
          buckets[pick].add(c);
          loads[pick] += c.weight;
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < count; i++)
              Expanded(
                child: _Column(
                  scrolls: scrolls,
                  cards: buckets[i],
                  padding: EdgeInsets.fromLTRB(
                    i == 0 ? padding.left : gap / 2,
                    padding.top,
                    i == count - 1 ? padding.right : gap / 2,
                    padding.bottom,
                  ),
                  gap: gap,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Column extends StatelessWidget {
  final List<UiCard> cards;
  final EdgeInsets padding;
  final double gap;
  final bool scrolls;
  const _Column({
    required this.cards,
    required this.padding,
    required this.gap,
    this.scrolls = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!scrolls) {
      return Padding(
        padding: padding.copyWith(bottom: padding.bottom + 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) SizedBox(height: gap),
              cards[i].child,
            ],
          ],
        ),
      );
    }
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [C.cream, C.cream, Colors.transparent],
        stops: [0.0, 0.90, 1.0],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: ListView.separated(
        padding: padding.copyWith(bottom: padding.bottom + 22),
        itemCount: cards.length,
        separatorBuilder: (_, __) => SizedBox(height: gap),
        itemBuilder: (_, i) => cards[i].child,
      ),
    );
  }
}

/// The bar every screen carries: the menu on the right, the club's money, the
/// title, and the way back.
class TopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final bool showBack;
  final bool showMoney;
  final String? current;
  final int? money;

  const TopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.showBack = true,
    this.showMoney = true,
    this.current,
    this.money,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.barBorder)),
      ),
      child: Row(
        children: [
          MenuButton(current: current),
          if (showMoney) ...[
            const SizedBox(width: 8),
            MoneyPill(amount: money ?? s.budget),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 17, weight: FontWeight.w700)),
                if (subtitleWidget != null)
                  subtitleWidget!
                else if (subtitle != null)
                  Text(subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
          if (showBack && Navigator.of(context).canPop())
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 6),
              child: RoundIconButton(
                icon: rtl ? Icons.chevron_right : Icons.chevron_left,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
        ],
      ),
    );
  }
}

class MoneyPill extends StatelessWidget {
  final int amount;
  const MoneyPill({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsetsDirectional.only(start: 6, end: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1B3E), Color(0xFF1A1821)],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: C.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: C.accent.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.payments, size: 13, color: C.cream),
          ),
          const SizedBox(width: 6),
          Text(egpShort(amount),
              style: numStyle(size: 15, weight: FontWeight.w700, color: C.cream)),
        ],
      ),
    );
  }
}

/// The page frame: bar on top, cards below.
class PageShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? trailing;
  final List<UiCard> cards;
  final Widget? body;
  final bool showBack;
  final bool showMoney;
  final String? current;
  final int? money;

  const PageShell({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.cards = const [],
    this.body,
    this.showBack = true,
    this.showMoney = true,
    this.current,
    this.money,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: AppState.I,
            builder: (context, _) => NestedScrollView(
              // The bar scrolls away first, then the page carries on: a
              // landscape phone keeps every point of height for the content.
              headerSliverBuilder: (context, inner) => [
                SliverToBoxAdapter(
                  child: TopBar(
                    title: title,
                    subtitle: subtitle,
                    subtitleWidget: subtitleWidget,
                    trailing: trailing,
                    showBack: showBack,
                    showMoney: showMoney,
                    current: current,
                    money: money,
                  ),
                ),
              ],
              body: body ?? CardColumns(cards: cards),
            ),
          ),
        ),
      ),
    );
  }
}

/// A coloured, glossy icon button with the count badge on its corner, the
/// shape the reference screens use for the top bar.
class IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int count;
  final VoidCallback? onTap;
  final String? label;
  final double size;
  /// A rendered 3D icon; when given it replaces the flat gradient tile.
  final String? asset;

  const IconChip({
    super.key,
    required this.icon,
    required this.color,
    this.count = 0,
    this.onTap,
    this.label,
    this.size = 40,
    this.asset,
  });

  @override
  Widget build(BuildContext context) {
    final chip = Stack(
      clipBehavior: Clip.none,
      children: [
        Image.asset(asset!,
            width: size,
            height: size,
            filterQuality: FilterQuality.high),
        if (count > 0)
          PositionedDirectional(
            top: -5,
            start: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 22),
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: C.green,
                shape: BoxShape.circle,
                border: Border.all(color: C.bg, width: 1.5),
              ),
              child: Text('$count',
                  style: numStyle(size: 15, weight: FontWeight.w800, color: C.bg)
                      .copyWith(height: 1.0)),
            ),
          ),
      ],
    );
    if (onTap == null) return chip;
    return InkWell(borderRadius: BorderRadius.circular(size * 0.3), onTap: onTap, child: chip);
  }
}

/// A card title row: heading on one side, the state of it on the other.
class CardHead extends StatelessWidget {
  final String title;
  final String? note;
  final Widget? trailing;
  const CardHead(this.title, {super.key, this.note, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 18, weight: FontWeight.w700)),
        ),
        if (note != null)
          Text(note!,
              maxLines: 1,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// A label above a value, the shape every stat block uses.
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const StatTile(this.label, this.value, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: C.surface2.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: numStyle(size: 18, weight: FontWeight.w700, color: color ?? C.cream)),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
        ],
      ),
    );
  }
}

/// A row that opens something: used for every list inside a card.
class TapRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? note;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  const TapRow({
    super.key,
    this.leading,
    required this.title,
    this.note,
    this.trailing,
    this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 10)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 16, weight: FontWeight.w600)),
              if (note != null)
                Text(note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
    if (onTap == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: row,
      );
    }
    return Material(
      color: selected ? C.accent.withValues(alpha: 0.14) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: row,
        ),
      ),
    );
  }
}

/// The one sentence a screen shows when its data is not there yet.
String notYet() => S.t('مفيش بيانات لسه', 'Nothing here yet');
