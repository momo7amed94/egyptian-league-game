import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/l10n.dart';
import '../data/models.dart';
import '../data/app_state.dart';
import '../data/media_store.dart';
import 'app_menu.dart';

String takeChars(String s, int n) => s.length <= n ? s : s.substring(0, n);

class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF241338), Color(0xFF12101A)],
        ),
      ),
      child: child,
    );
  }
}

/// The blurred pitch the cards sit on: soft centre circle and halfway line,
/// drawn faint so it reads as a background, not as a picture.
class _PitchGlow extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = C.cream.withValues(alpha: 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawLine(Offset(0, c.dy), Offset(size.width, c.dy), line);
    canvas.drawCircle(c, size.height * 0.34, line);
    canvas.drawCircle(c, 3, Paint()..color = C.cream.withValues(alpha: 0.06));
    final box = Rect.fromCenter(
        center: c, width: size.height * 0.9, height: size.height * 0.75);
    canvas.drawRect(box, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const RoundIconButton({super.key, required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: C.surface2.withValues(alpha: 0.75),
      shape: const CircleBorder(side: BorderSide(color: C.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 20, color: C.cream),
        ),
      ),
    );
  }
}

class LangToggle extends StatelessWidget {
  const LangToggle({super.key});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: C.surface2.withValues(alpha: 0.75),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: C.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: AppState.I.toggleLang,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            AppState.I.arabic ? 'EN' : 'ع',
            style: ts(size: 15, weight: FontWeight.w700, color: C.accent),
          ),
        ),
      ),
    );
  }
}

class BrandHeader extends StatelessWidget {
  final String? kicker;
  final String? trailingText;
  final Widget? trailing;
  final bool showBack;
  const BrandHeader({
    super.key,
    this.kicker,
    this.trailingText,
    this.trailing,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height < 520;
    return Container(
      height: short ? 46 : 72,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: C.barBorder)),
      ),
      child: Row(
        children: [
          const MenuButton(),
          const SizedBox(width: 6),
          if (showBack && Navigator.of(context).canPop())
            RoundIconButton(
              icon: Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_right
                  : Icons.chevron_left,
              onTap: () => Navigator.of(context).maybePop(),
            )
          else
            const SizedBox(width: 36),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('الدوري المصري',
                      style: ts(
                          size: 15,
                          weight: FontWeight.w700,
                          family: 'Almarai',
                          height: 1.0)),
                ],
              ),
            ),
          ),
          SizedBox(
            width: trailing == null ? 56 : 116,
            child: trailing ?? const LangToggle(),
          ),
        ],
      ),
    );
  }
}

/// A club name rendered as text, with the club's crest in front of it.
/// The game rule is that no club name appears without its crest.
class ClubNameLine extends StatelessWidget {
  final String text;
  final Club? club;
  final double badgeSize;
  final TextStyle? style;
  final int maxLines;
  final TextAlign? align;
  const ClubNameLine(
    this.text, {
    super.key,
    this.club,
    this.badgeSize = 15,
    this.style,
    this.maxLines = 1,
    this.align,
  });

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      maxLines: maxLines,
      overflow: maxLines == 1 ? TextOverflow.ellipsis : null,
      textAlign: align,
      style: style ?? ts(size: 15, weight: FontWeight.w400, color: C.muted),
    );
    if (club == null) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClubBadge(club: club, size: badgeSize),
        const SizedBox(width: 5),
        Flexible(child: label),
      ],
    );
  }
}

class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Widget? leading;
  final Widget? trailing;
  final bool showBack;
  final String? kicker;
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.leading,
    this.trailing,
    this.showBack = true,
    this.kicker,
  });

  @override
  Widget build(BuildContext context) {
    // A phone in landscape has 390 points of height: the header has to give
    // the page most of it, so on short screens it shrinks to one line.
    final short = MediaQuery.sizeOf(context).height < 520;
    return Column(
      children: [
        BrandHeader(kicker: kicker, trailing: trailing, showBack: showBack),
        Padding(
          padding: EdgeInsets.fromLTRB(16, short ? 6 : 12, 16, short ? 4 : 8),
          child: Column(
            children: [
              if (short)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(title, style: titleStyle(size: 21)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: subtitleWidget ??
                          (subtitle == null
                              ? const SizedBox.shrink()
                              : Text(subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ts(
                                      size: 15,
                                      weight: FontWeight.w400,
                                      color: C.muted))),
                    ),
                  ],
                )
              else
                Text(title,
                    textAlign: TextAlign.center,
                    style: titleStyle(size: 28)),
              if (!short && subtitleWidget != null)
                Padding(
                  padding: EdgeInsets.only(top: short ? 2 : 4),
                  child: subtitleWidget!,
                )
              else if (!short && subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(subtitle!,
                      textAlign: TextAlign.center,
                      style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class GoldChip extends StatelessWidget {
  final String label;
  const GoldChip({super.key, required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: C.badgeBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: C.badgeBorder),
      ),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ts(size: 15, weight: FontWeight.w700, color: C.badgeText)),
    );
  }
}

class ClubBadge extends StatelessWidget {
  final Club? club;
  final double size;
  const ClubBadge({super.key, this.club, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final c = club;
    // The crest sits on top of these initials, so a crest that has not been
    // decoded yet (or a club without one) still reads as that club instead of
    // an empty black circle.
    Widget initials() => Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: EdgeInsets.all(size * 0.06),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              takeChars(c?.name(AppState.I.arabic) ?? '?', 2),
              maxLines: 1,
              softWrap: false,
              style: ts(
                  size: size * 0.32,
                  color: C.muted,
                  weight: FontWeight.w700),
            ),
          ),
        );
    Widget fallback() => Container(
          color: C.surface2,
          alignment: Alignment.center,
          padding: EdgeInsets.all(size * 0.06),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              takeChars(c?.name(AppState.I.arabic) ?? '?', 2),
              maxLines: 1,
              softWrap: false,
              style: ts(size: size * 0.32, color: C.muted, weight: FontWeight.w700),
            ),
          ),
        );
    final bundled = c == null ? null : 'assets/logos_big/logo_${c.id}.png';
    final local = c == null ? null : MediaStore.I.clubFile(c.id);
    final asset = c?.logo ?? (c == null ? null : 'assets/logos/logo_${c.id}.png');
    Widget img;
    if (bundled != null) {
      img = Image.asset(bundled,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, __, ___) => fallback());
    } else if (local != null) {
      img = Image.file(local,
          fit: BoxFit.contain, filterQuality: FilterQuality.high);
    } else if (asset != null) {
      img = Image.asset(
        asset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => (c?.logoUrl == null)
            ? fallback()
            : Image.network(c!.logoUrl!, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => fallback()),
      );
    } else if (c?.logoUrl != null) {
      img = Image.network(c!.logoUrl!, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => fallback());
    } else {
      img = fallback();
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: C.surface,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF2A3A57), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(size * 0.08),
        child: Stack(fit: StackFit.expand, children: [initials(), img]),
      ),
    );
  }
}

Widget _networkOrFallback(Player p, Widget Function() fallback) {
  if (p.photo == null) return fallback();
  return Image.network(p.photo!,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      loadingBuilder: (c, child, prog) => prog == null ? child : fallback(),
      errorBuilder: (_, __, ___) => fallback());
}

class PlayerAvatar extends StatelessWidget {
  final Player? player;
  final double size;
  const PlayerAvatar({super.key, this.player, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final p = player;
    Widget fallback() => Container(
          color: C.accent.withValues(alpha: 0.38),
          alignment: Alignment.center,
          child: Text(
            takeChars(p?.ar ?? '?', 1),
            // Never under 15: a small avatar still carries a readable letter.
            style: ts(
                size: size * 0.40 < 15 ? 15 : size * 0.40,
                weight: FontWeight.w800,
                color: C.cream),
          ),
        );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: C.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        fallback(),
        () {
        if (p != null && kMediaBundled) {
          return Image.asset('assets/players/${p.id}.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => _networkOrFallback(p, fallback));
        }
        final local = p == null ? null : MediaStore.I.playerFile(p.id);
        if (local != null) {
          return Image.file(local,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => fallback());
        }
        if (p == null) return fallback();
        return Image.network(
          p.photo!,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          loadingBuilder: (c, child, prog) => prog == null ? child : fallback(),
          errorBuilder: (_, __, ___) => fallback(),
        );
      }(),
      ]),
    );
  }
}

class RatingPill extends StatelessWidget {
  final int? rating;
  final double size;
  const RatingPill({super.key, this.rating, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final col = ratingColor(rating);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: col.withValues(alpha: 0.16),
        border: Border.all(color: col.withValues(alpha: 0.55)),
      ),
      child: Text(
        rating?.toString() ?? '—',
        style: ts(
            size: size * 0.42 < 15 ? 15 : size * 0.42,
            weight: FontWeight.w700,
            color: col),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? note;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.note, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ts(size: 20, weight: FontWeight.w700)),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(note!,
                        style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  const CardBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: color == null
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1A1821), Color(0xFF281E37)],
              )
            : null,
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF433F44)),
        boxShadow: const [
          BoxShadow(color: Color(0x2E000000), blurRadius: 18, offset: Offset(0, 6)),
          BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: child,
    );
  }
}

class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  const GoldButton({super.key, required this.label, this.onTap, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: enabled
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF68299E), Color(0xFF4B1C74)],
                )
              : null,
          color: enabled ? null : C.surface2,
          border: Border.all(
              color: enabled ? const Color(0xFF4B1C74) : C.inputBorder),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                      color: Color(0x591FA34A), blurRadius: 12, offset: Offset(0, 4)),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: enabled ? onTap : null,
            child: Center(
              child: Text(label,
                  style: ts(
                      size: 15,
                      weight: FontWeight.w800,
                      color: enabled ? C.cream : C.muted)),
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyNote({super.key, required this.text, this.icon = Icons.schedule});

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Row(
        children: [
          Icon(icon, color: C.muted, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted)),
          ),
        ],
      ),
    );
  }
}

String groupLabel(String g) {
  switch (g) {
    case 'GK':
      return S.t('حراس', 'Keepers');
    case 'DEF':
      return S.t('دفاع', 'Defence');
    case 'MID':
      return S.t('وسط', 'Midfield');
    case 'FWD':
      return S.t('هجوم', 'Attack');
  }
  return g;
}

/// A page whose header rides with the content: the header scrolls away first,
/// then the body keeps going. The same shape as PageShell, for the screens that
/// draw their own ScreenHeader instead of the shared bar.
class ScreenShell extends StatelessWidget {
  final Widget header;
  final Widget body;
  const ScreenShell({super.key, required this.header, required this.body});

  @override
  Widget build(BuildContext context) => NestedScrollView(
        headerSliverBuilder: (context, inner) => [
          SliverToBoxAdapter(child: header),
        ],
        body: body,
      );
}

/// A page whose header rides the scroll. The header scrolls away like every
/// other page's, and the body still gets the full height of the screen so its
/// own rows keep the layout they were built for.
class ScrollAway extends StatelessWidget {
  final Widget header;
  final Widget body;
  const ScrollAway({super.key, required this.header, required this.body});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: Column(
            children: [
              header,
              SizedBox(height: box.maxHeight, child: body),
            ],
          ),
        ),
      );
}
