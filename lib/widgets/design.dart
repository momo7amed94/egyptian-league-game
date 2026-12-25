import 'package:flutter/material.dart';
import '../core/theme.dart';

/// The app's own design system, second pass: buttons, cards, chips, icon
/// buttons and stat tiles with depth, motion and a real answer to the finger.
///
/// Colours and type are the approved identity, untouched (C.* and ts/numStyle).
/// What lives here is form and behaviour: layered gradients, an inner
/// highlight, a soft shadow that lifts and settles, a press that compresses,
/// a ripple, hover and focus states, and loading and disabled states.

const double _r = 16;

enum AppButtonSize { large, medium, small }

extension on AppButtonSize {
  double get height => switch (this) {
        AppButtonSize.large => 54,
        AppButtonSize.medium => 48,
        AppButtonSize.small => 40,
      };
  double get font => switch (this) {
        AppButtonSize.large => 17,
        AppButtonSize.medium => 16,
        AppButtonSize.small => 15,
      };
  double get iconSize => switch (this) {
        AppButtonSize.large => 21,
        AppButtonSize.medium => 19,
        AppButtonSize.small => 17,
      };
  EdgeInsets get padding => switch (this) {
        AppButtonSize.large => const EdgeInsets.symmetric(horizontal: 22),
        AppButtonSize.medium => const EdgeInsets.symmetric(horizontal: 18),
        AppButtonSize.small => const EdgeInsets.symmetric(horizontal: 14),
      };
}

enum AppButtonKind { primary, secondary, ghost }

class AppButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onTap;
  final AppButtonKind kind;
  final AppButtonSize size;
  final bool loading;
  final bool expand;

  const AppButton({
    super.key,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.onTap,
    this.kind = AppButtonKind.primary,
    this.size = AppButtonSize.medium,
    this.loading = false,
    this.expand = true,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.onTap,
    this.size = AppButtonSize.medium,
    this.loading = false,
    this.expand = true,
  })  : kind = AppButtonKind.secondary,
        super();

  const AppButton.ghost({
    super.key,
    required this.label,
    this.icon,
    this.trailingIcon,
    this.onTap,
    this.size = AppButtonSize.medium,
    this.loading = false,
    this.expand = false,
  })  : kind = AppButtonKind.ghost,
        super();

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _down = false;
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null && !widget.loading;
    final s = widget.size;

    // The palette per kind: two gradient stops, a rim, and the text colour.
    final (top, bottom, rim, fg) = switch (widget.kind) {
      AppButtonKind.primary => (
          const Color(0xFF8B3FCB),
          const Color(0xFF4B1C74),
          const Color(0xFFA863E4),
          C.cream,
        ),
      AppButtonKind.secondary => (
          const Color(0xFF2E2440),
          const Color(0xFF1F1A2B),
          C.accentSoft.withValues(alpha: 0.5),
          C.cream,
        ),
      AppButtonKind.ghost => (
          Colors.transparent,
          Colors.transparent,
          C.line,
          C.accentSoft,
        ),
    };

    final pressed = _down && enabled;
    final lit = enabled && (_hover || _focus);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: enabled ? (_) => setState(() => _hover = true) : null,
        onExit: enabled ? (_) => setState(() => _hover = false) : null,
        child: Focus(
          canRequestFocus: enabled,
          onFocusChange: (f) => setState(() => _focus = f),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled ? (_) => setState(() => _down = true) : null,
            onTapCancel: enabled ? () => setState(() => _down = false) : null,
            onTapUp: enabled ? (_) => setState(() => _down = false) : null,
            onTap: enabled ? widget.onTap : null,
            child: AnimatedScale(
              scale: pressed ? 0.94 : 1,
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                height: s.height,
                padding: s.padding,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_r),
                  gradient: enabled && widget.kind != AppButtonKind.ghost
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: pressed
                              ? [bottom, bottom.withValues(alpha: 0.92)]
                              : [top, bottom],
                        )
                      : null,
                  color: !enabled
                      ? C.surface2.withValues(alpha: 0.6)
                      : (widget.kind == AppButtonKind.ghost
                          ? (pressed ? C.surface2 : Colors.transparent)
                          : null),
                  border: Border.all(
                    color: !enabled
                        ? C.inputBorder
                        : (lit ? rim : rim.withValues(alpha: 0.55)),
                    width: lit ? 1.6 : 1,
                  ),
                  boxShadow: enabled && widget.kind != AppButtonKind.ghost
                      ? [
                          // The soft drop that lifts the button off the page.
                          BoxShadow(
                            color: Colors.black.withValues(alpha: pressed ? 0.25 : 0.42),
                            blurRadius: pressed ? 6 : 16,
                            offset: Offset(0, pressed ? 1 : 7),
                          ),
                          // The colour glow underneath.
                          BoxShadow(
                            color: top.withValues(alpha: pressed ? 0.10 : (lit ? 0.38 : 0.24)),
                            blurRadius: pressed ? 8 : 22,
                            offset: Offset(0, pressed ? 2 : 9),
                          ),
                        ]
                      : null,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // A one-pixel highlight along the top edge: what makes a
                    // flat fill read as a raised surface.
                    if (enabled && widget.kind != AppButtonKind.ghost)
                      Positioned(
                        top: 1.5,
                        left: _r,
                        right: _r,
                        child: Container(
                          height: 1.2,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            gradient: LinearGradient(colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: pressed ? 0.10 : 0.30),
                              Colors.white.withValues(alpha: 0.0),
                            ]),
                          ),
                        ),
                      ),
                    Row(
                      mainAxisSize:
                          widget.expand ? MainAxisSize.max : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.loading)
                          SizedBox(
                            width: s.iconSize,
                            height: s.iconSize,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: fg.withValues(alpha: 0.9),
                            ),
                          )
                        else if (widget.icon != null)
                          Icon(widget.icon,
                              size: s.iconSize,
                              color: enabled ? fg : C.faint),
                        if (widget.loading || widget.icon != null)
                          const SizedBox(width: 9),
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(
                              size: s.font,
                              weight: FontWeight.w700,
                              color: enabled
                                  ? (widget.loading
                                      ? fg.withValues(alpha: 0.75)
                                      : fg)
                                  : C.faint,
                            ),
                          ),
                        ),
                        if (widget.trailingIcon != null) ...[
                          const SizedBox(width: 8),
                          Icon(widget.trailingIcon,
                              size: s.iconSize,
                              color: enabled ? fg.withValues(alpha: 0.9) : C.faint),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
  final bool selected;

  const AppIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.size = 44,
    this.filled = true,
    this.selected = false,
  });

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final active = widget.selected || _hover;
    return Tooltip(
      message: widget.tooltip ?? '',
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: enabled ? (_) => setState(() => _hover = true) : null,
        onExit: enabled ? (_) => setState(() => _hover = false) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _down = true) : null,
          onTapCancel: enabled ? () => setState(() => _down = false) : null,
          onTapUp: enabled ? (_) => setState(() => _down = false) : null,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down ? 0.92 : 1,
            duration: const Duration(milliseconds: 90),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: widget.filled && enabled
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF2E2440), Color(0xFF1D1828)],
                      )
                    : null,
                color: !widget.filled ? Colors.transparent : null,
                border: Border.all(
                  color: !enabled
                      ? C.inputBorder
                      : (active ? C.accent : C.line),
                  width: active ? 1.6 : 1,
                ),
                boxShadow: enabled && widget.filled
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: _down ? 0.2 : 0.35),
                          blurRadius: _down ? 4 : 10,
                          offset: Offset(0, _down ? 1 : 4),
                        ),
                      ]
                    : null,
              ),
              child: Icon(widget.icon,
                  size: widget.size * 0.45,
                  color: enabled ? (active ? C.accentSoft : C.cream) : C.faint),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card: the surface everything else sits on. A tappable card lifts on
/// hover, compresses on press, and answers with a rim.
class AppCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final bool selected;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.selected = false,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tappable = widget.onTap != null;
    return MouseRegion(
      cursor: tappable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: tappable ? (_) => setState(() => _hover = true) : null,
      onExit: tappable ? (_) => setState(() => _hover = false) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: tappable ? (_) => setState(() => _down = true) : null,
        onTapCancel: tappable ? () => setState(() => _down = false) : null,
        onTapUp: tappable ? (_) => setState(() => _down = false) : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.985 : 1,
          duration: const Duration(milliseconds: 100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: widget.padding,
            transform: Matrix4.translationValues(0, _hover && !_down ? -1.5 : 0, 0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF211B2C), Color(0xFF191521)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: widget.selected
                    ? C.accent
                    : (_hover || _down ? C.accentSoft : C.line),
                width: widget.selected ? 1.6 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _down ? 0.2 : 0.3),
                  blurRadius: _down ? 6 : 14,
                  offset: Offset(0, _down ? 1 : 6),
                ),
                if (widget.selected)
                  BoxShadow(
                    color: C.accent.withValues(alpha: 0.30),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// A pill: filters, tags, status. Selection animates instead of jumping.
class AppChip extends StatefulWidget {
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
  State<AppChip> createState() => _AppChipState();
}

class _AppChipState extends State<AppChip> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            gradient: active
                ? LinearGradient(colors: [
                    C.accent.withValues(alpha: 0.55),
                    C.accent.withValues(alpha: 0.22),
                  ])
                : null,
            color: active ? null : C.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: active ? C.accent : C.line, width: active ? 1.5 : 1),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: C.accent.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon,
                    size: 15, color: active ? C.cream : C.muted),
                const SizedBox(width: 6),
              ],
              Text(widget.label,
                  style: ts(
                      size: 15,
                      weight: active ? FontWeight.w700 : FontWeight.w400,
                      color: active ? C.cream : C.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One number with its name. A new value slides in instead of blinking.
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
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    (accent ?? C.accent).withValues(alpha: 0.35),
                    (accent ?? C.accent).withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                    color: (accent ?? C.accent).withValues(alpha: 0.5)),
              ),
              child: Icon(icon, size: 19, color: accent ?? C.accentSoft),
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
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                              begin: const Offset(0, 0.35), end: Offset.zero)
                          .animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(value,
                      key: ValueKey(value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: numStyle(size: 19, weight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
