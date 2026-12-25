import 'package:flutter/material.dart';
import '../core/responsive.dart';

/// The frame every sheet and dialog in the app is built on.
///
/// The middle scrolls when the content is taller than the screen, and the
/// primary action sits below it, always on screen. A phone in landscape (390
/// logical pixels tall) therefore never cuts the confirm button off, which is
/// exactly what a fixed-height column used to do.
class SheetFrame extends StatelessWidget {
  /// The body: everything above the primary action.
  final Widget content;

  /// The primary action, pinned to the bottom of the sheet. It is never
  /// scrolled away and never clipped.
  final Widget? footer;

  /// Extra padding around [content].
  final EdgeInsets padding;

  const SheetFrame({
    super.key,
    required this.content,
    this.footer,
    this.padding = const EdgeInsets.fromLTRB(22, 16, 22, 4),
  });

  @override
  Widget build(BuildContext context) {
    final maxH = R.sheetMaxHeight(context);
    final maxW = R.sheetMaxWidth(context);
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH, maxWidth: maxW),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: padding,
                child: content,
              ),
            ),
            if (footer != null)
              Padding(
                padding: EdgeInsets.fromLTRB(22, 8, 22, 22 * R.artScale(context)),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}
