import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// A glossy, three-dimensional icon drawn in code: gradient body, top gloss,
/// inner bottom shadow, drop shadow and a light rim. No image assets.
class Icon3D extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final int count;
  final VoidCallback? onTap;

  const Icon3D({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
    this.count = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final light = Color.lerp(color, C.cream, 0.42)!;
    final dark = Color.lerp(color, Colors.black, 0.30)!;
    final radius = size * 0.32;
    final chip = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [light, color, dark],
              stops: const [0.0, 0.55, 1.0],
            ),
            border: Border.all(color: const Color(0x66FFFFFF), width: 1),
            boxShadow: [
              BoxShadow(
                  color: dark.withValues(alpha: 0.55),
                  blurRadius: size * 0.22,
                  offset: Offset(0, size * 0.10)),
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: size * 0.30,
                  offset: Offset(0, size * 0.06)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Stack(
              children: [
                // top gloss
                Positioned(
                  top: 0,
                  left: size * 0.06,
                  right: size * 0.06,
                  height: size * 0.42,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                          top: Radius.circular(radius),
                          bottom: Radius.circular(size * 0.30)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          C.cream.withValues(alpha: 0.55),
                          C.cream.withValues(alpha: 0.02),
                        ],
                      ),
                    ),
                  ),
                ),
                // inner shadow at the bottom
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: size * 0.34,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.26),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // glyph with its own drop shadow
                Center(
                  child: Stack(
                    children: [
                      Transform.translate(
                        offset: Offset(0, size * 0.035),
                        child: Icon(icon,
                            size: size * 0.52,
                            color: Colors.black.withValues(alpha: 0.28)),
                      ),
                      Icon(icon,
                          size: size * 0.52,
                          color: C.surface,
                          shadows: [
                            Shadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 2,
                                offset: const Offset(0, 1)),
                          ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (count > 0)
          PositionedDirectional(
            top: -5,
            start: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 19),
              height: 19,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF5BE07C), Color(0xFF22A344)],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: C.topBar, width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 1)),
                ],
              ),
              child: Text('$count',
                  style: const TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 11,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      color: C.cream)),
            ),
          ),
      ],
    );
    if (onTap == null) return chip;
    return InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: chip);
  }
}

/// A stadium drawn in code: dark stands, a lit pitch in perspective and a glow
/// from above. Blurred a little so text stays readable on top of it.
class StadiumBackdrop extends StatelessWidget {
  final double blur;
  final bool dark;
  const StadiumBackdrop({super.key, this.blur = 0, this.dark = false});

  @override
  Widget build(BuildContext context) {
    Widget art = CustomPaint(
      painter: _StadiumPainter(dark: dark),
      size: Size.infinite,
    );
    if (blur > 0) {
      art = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: art,
      );
    }
    return art;
  }
}

class _StadiumPainter extends CustomPainter {
  final bool dark;
  _StadiumPainter({this.dark = false});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, 0, w, h);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF05040B), Color(0xFF1A1030)],
        ).createShader(rect),
    );

    final cx = w / 2;
    final cy = h * 0.40;
    final pitchW = w * 0.58;
    final pitchH = h * 0.34;

    // night sky stars
    final starRnd = math.Random(11);
    for (var i = 0; i < 90; i++) {
      final sx = starRnd.nextDouble() * w;
      final sy = starRnd.nextDouble() * h * 0.55;
      canvas.drawCircle(
        Offset(sx, sy),
        0.5 + starRnd.nextDouble() * 0.7,
        Paint()..color = const Color(0xFFEFE7DA).withValues(alpha: 0.16),
      );
    }

    // stadium bowl: outer tiers first, then inner ones on top
    const tiers = 6;
    for (var i = tiers; i >= 1; i--) {
      final grow = 1.05 + i * 0.115;
      final tier = Rect.fromCenter(
        center: Offset(cx, cy),
        width: pitchW * grow,
        height: pitchH * grow,
      );
      canvas.drawOval(
        tier,
        Paint()
          ..color = Color.lerp(
              const Color(0xFF160F26), const Color(0xFF402B5E), 1 - i / tiers)!,
      );
      canvas.drawOval(
        tier,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xFF8A66B8).withValues(alpha: 0.45),
      );
    }

    // crowd dots packed inside the stands band
    final rnd = math.Random(7);
    for (var i = 0; i < 1400; i++) {
      final a = rnd.nextDouble() * 6.28318;
      final r = 1.14 + rnd.nextDouble() * 0.92;
      final x = cx + math.cos(a) * (pitchW * 0.5) * r;
      final y = cy + math.sin(a) * (pitchH * 0.5) * r;
      if (x < 2 || x > w - 2 || y < 2 || y > h - 2) continue;
      final c = [
        const Color(0xFFFFE9A8),
        const Color(0xFFCFE3FF),
        const Color(0xFFE8A0A0),
        const Color(0xFFC79BF0),
        const Color(0xFF9BE7C4),
      ][rnd.nextInt(5)];
      canvas.drawCircle(
          Offset(x, y), 0.55 + rnd.nextDouble() * 0.8, Paint()..color = c.withValues(alpha: 0.42));
    }

    // four floodlight towers
    for (final corner in [
      Offset(w * 0.045, h * 0.06),
      Offset(w * 0.955, h * 0.06),
      Offset(w * 0.045, h * 0.94),
      Offset(w * 0.955, h * 0.94),
    ]) {
      final up = corner.dy < h * 0.5;
      canvas.drawRect(
        Rect.fromLTWH(corner.dx - 1.3, up ? corner.dy : corner.dy - h * 0.10, 2.6, h * 0.10),
        Paint()..color = const Color(0xFF2A2036),
      );
      final head = Offset(corner.dx, up ? corner.dy : corner.dy - h * 0.10);
      canvas.drawCircle(
        head,
        w * 0.06,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFF6D6).withValues(alpha: 0.26),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: head, radius: w * 0.06)),
      );
      canvas.drawCircle(head, 2.4, Paint()..color = const Color(0xFFFFF6D6));
    }

    // pitch with perspective: narrower at the far end
    final pitchTop = cy - pitchH / 2;
    final pitchBottom = cy + pitchH / 2;
    final farHalf = pitchW * 0.32;
    final nearHalf = pitchW * 0.70;
    final path = Path()
      ..moveTo(cx - farHalf, pitchTop)
      ..lineTo(cx + farHalf, pitchTop)
      ..lineTo(cx + nearHalf, pitchBottom)
      ..lineTo(cx - nearHalf, pitchBottom)
      ..close();
    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Rect.fromLTRB(0, pitchTop, w, pitchBottom),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C6E36), Color(0xFF39B45C)],
        ).createShader(Rect.fromLTRB(0, pitchTop, w, pitchBottom)),
    );
    const stripes = 7;
    for (var i = 0; i < stripes; i++) {
      if (i.isEven) continue;
      final y0 = pitchTop + (pitchBottom - pitchTop) * (i / stripes);
      final y1 = pitchTop + (pitchBottom - pitchTop) * ((i + 1) / stripes);
      canvas.drawRect(Rect.fromLTRB(0, y0, w, y1), Paint()..color = const Color(0x14FFFFFF));
    }
    canvas.restore();

    final line = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(path, line);
    final midY = (pitchTop + pitchBottom) / 2;
    final midHalf = (farHalf + nearHalf) / 2;
    canvas.drawLine(Offset(cx - midHalf, midY), Offset(cx + midHalf, midY), line);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, midY),
        width: pitchW * 0.22,
        height: pitchH * 0.30,
      ),
      line,
    );
    // near penalty box + goal
    final boxTop = pitchBottom - (pitchBottom - pitchTop) * 0.30;
    canvas.drawPath(
      Path()
        ..moveTo(cx - nearHalf * 0.60, boxTop)
        ..lineTo(cx + nearHalf * 0.60, boxTop)
        ..lineTo(cx + nearHalf * 0.70, pitchBottom)
        ..lineTo(cx - nearHalf * 0.70, pitchBottom)
        ..close(),
      line,
    );
    canvas.drawRect(
      Rect.fromLTRB(cx - nearHalf * 0.22, pitchBottom - 2, cx + nearHalf * 0.22, pitchBottom),
      Paint()..color = const Color(0xCCFFFFFF),
    );
    // far penalty box
    final farBoxBottom = pitchTop + (pitchBottom - pitchTop) * 0.20;
    canvas.drawPath(
      Path()
        ..moveTo(cx - farHalf * 0.52, pitchTop)
        ..lineTo(cx + farHalf * 0.52, pitchTop)
        ..lineTo(cx + farHalf * 0.60, farBoxBottom)
        ..lineTo(cx - farHalf * 0.60, farBoxBottom)
        ..close(),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant _StadiumPainter old) => old.dark != dark;
}

