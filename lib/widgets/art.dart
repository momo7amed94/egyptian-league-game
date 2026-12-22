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
    final light = Color.lerp(color, Colors.white, 0.42)!;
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
                          Colors.white.withValues(alpha: 0.55),
                          Colors.white.withValues(alpha: 0.02),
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
                          color: Colors.white,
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
                      color: Colors.white)),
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

    // sky and floodlight glow
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF04182B), Color(0xFF0A2A4A)],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.85),
          radius: 1.1,
          colors: [
            const Color(0xFF7FC8FF).withValues(alpha: dark ? 0.10 : 0.12),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    // stands
    final standTop = h * 0.06;
    final standBottom = h * 0.42;
    canvas.drawRect(
      Rect.fromLTRB(0, standTop, w, standBottom),
      Paint()..color = const Color(0xFF0A2A4A),
    );
    for (var i = 0; i < 5; i++) {
      final y = standTop + (standBottom - standTop) * (i / 5);
      canvas.drawRect(
        Rect.fromLTRB(0, y, w, y + (standBottom - standTop) / 5),
        Paint()
          ..color = Color.lerp(const Color(0xFF0A2A4A), const Color(0xFF14446B),
              i / 5)!,
      );
      canvas.drawLine(
        Offset(0, y),
        Offset(w, y),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.05)
          ..strokeWidth = 1,
      );
    }
    // crowd speckle
    final rnd = math.Random(11);
    for (var i = 0; i < 320; i++) {
      final x = rnd.nextDouble() * w;
      final y = standTop + rnd.nextDouble() * (standBottom - standTop);
      final c = [
        const Color(0xFFFFE9A8),
        const Color(0xFFBFD8F2),
        const Color(0xFFE8A0A0),
      ][rnd.nextInt(3)];
      canvas.drawCircle(
        Offset(x, y),
        1.1 + rnd.nextDouble() * 1.2,
        Paint()..color = c.withValues(alpha: 0.30),
      );
    }

    // pitch in perspective
    final pitchTop = standBottom;
    final pitch = Rect.fromLTRB(0, pitchTop, w, h);
    canvas.drawRect(
      pitch,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E7A3A), Color(0xFF2E9E4F)],
        ).createShader(pitch),
    );
    // mowing stripes that widen towards the camera
    final stripes = 12;
    for (var i = 0; i < stripes; i++) {
      if (i.isEven) continue;
      final t0 = i / stripes;
      final t1 = (i + 1) / stripes;
      final inset0 = w * 0.10 * (1 - t0);
      final inset1 = w * 0.10 * (1 - t1);
      final path = Path()
        ..moveTo(w * t0 + inset0, pitchTop)
        ..lineTo(w * t1 + inset1, pitchTop)
        ..lineTo(w * t1, h)
        ..lineTo(w * t0, h)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0x18FFFFFF));
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawLine(Offset(0, pitchTop), Offset(w, pitchTop), line);
    // halfway line and centre circle
    canvas.drawLine(Offset(w / 2, pitchTop), Offset(w / 2, h), line);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, pitchTop + (h - pitchTop) * 0.45),
        width: w * 0.42,
        height: (h - pitchTop) * 0.55,
      ),
      line,
    );
    // penalty boxes
    canvas.drawPath(
      Path()
        ..moveTo(0, pitchTop + (h - pitchTop) * 0.10)
        ..lineTo(w * 0.13, pitchTop + (h - pitchTop) * 0.26)
        ..lineTo(w * 0.13, h)
        ..lineTo(0, h)
        ..close(),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w, pitchTop + (h - pitchTop) * 0.10)
        ..lineTo(w * 0.87, pitchTop + (h - pitchTop) * 0.26)
        ..lineTo(w * 0.87, h)
        ..lineTo(w, h)
        ..close(),
      line,
    );

    if (dark) {
      canvas.drawRect(rect, Paint()..color = const Color(0x66031829));
    }
  }

  @override
  bool shouldRepaint(covariant _StadiumPainter oldDelegate) => oldDelegate.dark != dark;
}
