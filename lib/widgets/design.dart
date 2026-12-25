import 'package:flutter/material.dart';
import '../core/theme.dart';

/// The app's own design system: buttons, cards, chips, icon buttons and stat
/// tiles. One place for the shape, the states and the motion, so every screen
/// speaks the same language instead of each one drawing its own box.
///
/// Colours and type stay exactly as they are (C.* and ts/numStyle); what this
/// file adds is form: radius, depth, press feedback, loading and disabled
/// states, and a real action behind every element.

const double _radius = 14;
const double _tapHeight = 48;

/// A button with a state for everything: normal, pressed, disabled, loading.
class AppButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final AppButtonKind kind;
  final bool loading;
  final bool expand;

  const AppButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.kind = AppButtonKind.primary,
    this.loading = false,
    this.expand = true,
  });

  const AppButton.secondary(
      {super.key,
      required this.label,
      this.icon,
      this.onTap,
      this.loading = false,
      this.expand = true})
      : kind = AppButtonKind.secondary;

  const AppButton.ghost(
      {super.key,
      required this.label,
      this.icon,
      this.onTap,
      this.loading = false,
      this.expand = false})
      : kind = AppButtonKind.ghost;

  @override
  State<AppButton> createState() => _AppButtonState();
}

enum AppButtonKind { primary, secondary, ghost }

class _AppButtonState extends State<AppButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null && !widget.loading;
    final (bg, border, fg) = switch (widget.kind) {
      AppButtonKind.primary => (
          const [Color(0xFF7B33B8), Color(0xFF4B1C74)],
          const Color(0xFF8F4BD0),
          C.cream,
        ),
      AppButtonKind.secondary => (
          const [C.surface2, C.surface2],
          C.accentSoft.withValues(alpha: 0.55),
          C.cream,
        ),
      AppButtonKind.ghost => (
          const [Colors.transparent, Colors.transparent],
          C.line,
          C.accentSoft,
        ),
    };

    final body = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      height: _tapHeight,
      padding: EdgeInsets.symmetric(horizontal: widget.kind == AppButtonKind.ghost ? 14 : 18),
      decoration: BoxDecoration(
        gradient: enabled && widget.kind == AppButtonKind.primary
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _down ? [bg[1], bg[0]] : bg,
              )
            : (enabled ? LinearGradient(colors: [bg[0], bg[1]]) : null),
        color: enabled
            ? null
            : (widget.kind == AppButtonKind.ghost ? Colors.transparent : C.surface2),
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(
            color: enabled ? border : C.inputBorder, width: _down ? 2 : 1),
        boxShadow: enabled && widget.kind == AppButtonKind.primary
            ? [
                BoxShadow(
                  color: C.accent.withValues(alpha: _down ? 0.10 : 0.30),
                  blurRadius: _down ? 4 : 14,
                  offset: Offset(0, _down ? 1 : 5),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.loading)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: C.cream),
            )
          else if (widget.icon != null)
            Icon(widget.icon,
                size: 19, color: enabled ? fg : C.faint),
          if (widget.loading || widget.icon != null) const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(
                size: 16,
                weight: FontWeight.w700,
                color: enabled ? fg : C.faint,
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled ? widget.onTap : null,
        child: widget.expand ? SizedBox(width: double.infinity, child: body) : body,
      ),
    );
  }
}

/// A round icon button with the same press language as the buttons.
class AppIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final bool filled;

  const AppIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.size = 44,
    this.filled = true,
  });

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final btn = AnimatedContainer(
      duration: const Duration(milliseconds: 110),
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.filled
            ? (enabled ? C.surface2 : C.surface)
            : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
            color: _down ? C.accent : (enabled ? C.line : C.inputBorder)),
      ),
      child: Icon(widget.icon,
          size: widget.size * 0.45, color: enabled ? C.cream : C.faint),
    );
    return Tooltip(
      message: widget.tooltip ?? '',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.onTap,
        child: btn,
      ),
    );
  }
}

/// A card: the container everything else sits in. Tappable cards answer the
/// press, so a card that looks interactive always is.
class AppCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? tint;
  final bool selected;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.tint,
    this.selected = false,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel:
          widget.onTap == null ? null : () => setState(() => _down = false),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.tint ?? C.surface.withValues(alpha: _down ? 0.75 : 0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: widget.selected
                ? C.accent
                : (_down ? C.accentSoft : C.line),
            width: widget.selected ? 1.5 : 1,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}

/// A small pill: filters, tags, status.
class AppChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final active = selected;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? C.accent.withValues(alpha: 0.22) : C.surface2,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: active ? C.accent : C.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: active ? C.accentSoft : C.muted),
              const SizedBox(width: 6),
            ],
            Text(label,
                style: ts(
                    size: 15,
                    weight: active ? FontWeight.w700 : FontWeight.w400,
                    color: active ? C.accentSoft : C.cream)),
          ],
        ),
      ),
    );
  }
}

/// One number with its name: the tile every stat screen is built from.
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData? icon;
  final Color? accent;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: (accent ?? C.accent).withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: accent ?? C.accentSoft),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(
                        size: 15, weight: FontWeight.w400, color: C.muted)),
                const SizedBox(height: 2),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: numStyle(size: 19, weight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
