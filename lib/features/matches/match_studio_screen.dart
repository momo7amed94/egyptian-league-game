import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import 'live_match_screen.dart';

/// The pre-match studio: a stage with two analysts behind the desk, the big
/// screen behind them carrying the fixture, the header with the two crests and
/// the round, and the commentary bubble that walks through a few lines before
/// the match starts.
class MatchStudioScreen extends StatefulWidget {
  final Fixture? fixture;
  const MatchStudioScreen({super.key, this.fixture});

  @override
  State<MatchStudioScreen> createState() => _MatchStudioScreenState();
}

class _MatchStudioScreenState extends State<MatchStudioScreen> {
  int _line = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (!mounted) return;
      setState(() => _line = (_line + 1) % _lines().length);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  List<String> _lines() => [
        S.t('المباراة النهارده محتاجة تركيز من أول دقيقة.',
            'This one needs focus from the first minute.'),
        S.t('التشكيلة بتقول إن الفريقين داخلين يلعبوا كرة.',
            'Both line-ups say they came to play.'),
        S.t('الوسط هو مفتاح اللقاء، ومين يمسك الكرة أطول.',
            'Midfield decides it: whoever holds the ball longer.'),
        S.t('الكرة هتتحرك بسرعة، والفرص هتيجي من الأطراف.',
            'It will move fast, and the chances will come from the flanks.'),
      ];

  Fixture? _pick(AppState s) {
    if (widget.fixture != null) return widget.fixture;
    return s.myFixture;
  }

  void _continue() {
    final f = _pick(AppState.I);
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => LiveMatchScreen(fixture: f)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final f = _pick(s);
    final home = f == null ? null : s.clubById(f.homeId);
    final away = f == null ? null : s.clubById(f.awayId);
    final round = f?.round ?? s.currentRound;
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(s, home, away, round),
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final w = box.maxWidth;
                  final h = box.maxHeight;
                  final screenW = w * 0.75;
                  final screenH = h * 0.50;
                  final compact = h < 500;
                  final analystH =
                      (h * (compact ? 0.40 : 0.46)).clamp(84.0, 340.0);
                  final leftCx = w * 0.36;
                  final rightCx = w * 0.64;
                  final bubbleW = math.min(w * 0.62, 520.0);
                  return Stack(
                    children: [
                      // studio floor
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: h * 0.56,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF241338), Color(0xFF0B0714)],
                            ),
                          ),
                        ),
                      ),
                      // back wall glow behind the screen
                      Positioned(
                        left: w * 0.5 - screenW * 0.72,
                        top: -h * 0.10,
                        width: screenW * 1.44,
                        height: screenH * 1.6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                C.accent.withValues(alpha: 0.30),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      // the big screen
                      Positioned(
                        left: w * 0.5 - screenW / 2,
                        top: h * 0.04,
                        width: screenW,
                        height: screenH,
                        child: _bigScreen(s, home, away, round),
                      ),
                      // overhead spotlights falling on the analysts
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _SpotlightPainter(
                              leftCx: leftCx / w,
                              rightCx: rightCx / w,
                              headY: (h - h * 0.12 - analystH * 0.68) / h,
                            ),
                          ),
                        ),
                      ),
                      // analysts, standing behind the desk
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: h * 0.12,
                        child: SizedBox(
                          height: analystH,
                          child: Stack(
                            children: [
                              Positioned(
                                left: leftCx - analystH * 0.39,
                                bottom: 0,
                                child: _analyst(analystH, true, false),
                              ),
                              Positioned(
                                left: rightCx - analystH * 0.39,
                                bottom: 0,
                                child: _analyst(analystH * 0.97, false, true),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // the curved analysis desk
                      Positioned(
                        left: w * 0.20,
                        right: w * 0.20,
                        bottom: 0,
                        height: h * 0.17,
                        child: _desk(showLabel: !compact),
                      ),
                      // commentary bubble: over the speaker on tall screens,
                      // on the back wall beside the screen on short ones
                      if (compact)
                        Positioned(
                          left: w * 0.03,
                          top: h * 0.10,
                          width: math.min(w * 0.38, 310),
                          child: _bubble(),
                        )
                      else
                        Positioned(
                          left: (leftCx - bubbleW / 2).clamp(6.0, w - bubbleW - 6),
                          bottom: h * 0.12 + analystH * 0.72,
                          width: bubbleW,
                          child: _bubble(),
                        ),
                      // buttons
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: h * 0.015,
                        child: Center(child: _continueButton()),
                      ),
                      Positioned(
                        left: w * 0.03,
                        bottom: h * 0.015,
                        child: _skipButton(),
                      ),
                      if (!compact)
                        Positioned(
                          left: w * 0.03,
                          top: h * 0.03,
                          child: _liveChip(),
                        ),
                    ],
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- header

  Widget _header(AppState s, Club? home, Club? away, int round) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF241338), Color(0xFF1A1030)],
        ),
        border: Border(bottom: BorderSide(color: C.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(child: _side(s, home, false)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(S.t('الجولة $round', 'Round $round'),
                    style: ts(size: 12, weight: FontWeight.w600, color: C.muted)),
                Text('VS',
                    style: numStyle(
                        size: 30, weight: FontWeight.w900, color: C.warning)),
              ],
            ),
          ),
          Expanded(child: _side(s, away, true)),
        ],
      ),
    );
  }

  Widget _side(AppState s, Club? c, bool mirror) {
    final badge = ClubBadge(club: c, size: 44);
    final texts = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
      crossAxisAlignment:
          mirror ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(c?.name(s.arabic) ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(size: 15, weight: FontWeight.w800, color: C.cream)),
        const SizedBox(height: 2),
        Text(S.t('مدير الفريق', 'Manager'),
            style: ts(size: 11, weight: FontWeight.w600, color: C.muted)),
      ],
      ),
    );
    return Row(
      mainAxisAlignment:
          mirror ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: mirror
          ? [badge, const SizedBox(width: 8), Flexible(child: texts)]
          : [Flexible(child: texts), const SizedBox(width: 8), badge],
    );
  }

  // -------------------------------------------------------------- screen

  Widget _bigScreen(AppState s, Club? home, Club? away, int round) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF0A0612), width: 6),
        boxShadow: [
          BoxShadow(
              color: C.accent.withValues(alpha: 0.35),
              blurRadius: 30,
              offset: const Offset(0, 8)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1B1030), Color(0xFF2A1145)],
              ),
            ),
          ),
          // faint pitch lines on the screen
          CustomPaint(painter: _ScreenPitchPainter()),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClubBadge(club: home, size: 54),
                  const SizedBox(height: 6),
                  Text(home?.name(s.arabic) ?? '',
                      style: ts(
                          size: 13, weight: FontWeight.w700, color: C.cream)),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                // The studio screen is short on a landscape phone: the middle
                // block scales down instead of overflowing by a pixel.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(S.t('استوديو التحليل', 'Match studio'),
                        style: ts(
                            size: 14, weight: FontWeight.w800, color: C.cream)),
                    Text('VS',
                        style: numStyle(
                            size: 34, weight: FontWeight.w900, color: C.warning)),
                    Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0x6612101A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(S.t('الجولة $round', 'Round $round'),
                          style: ts(
                              size: 12, weight: FontWeight.w600, color: C.cream)),
                    ),
                  ],
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClubBadge(club: away, size: 54),
                  const SizedBox(height: 6),
                  Text(away?.name(s.arabic) ?? '',
                      style: ts(
                          size: 13, weight: FontWeight.w700, color: C.cream)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ analysts

  Widget _analyst(double height, bool light, bool mirrored) {
    return SizedBox(
      width: height * 0.78,
      height: height,
      child: CustomPaint(
          painter: _AnalystPainter(light: light, mirrored: mirrored)),
    );
  }

  Widget _desk({bool showLabel = true}) {
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Positioned.fill(child: CustomPaint(painter: _DeskPainter())),
        if (showLabel)
        Positioned(
          bottom: 8,
          child: Text(S.t('الدوري المصري', 'Egyptian League'),
              style: ts(
                  size: 15,
                  weight: FontWeight.w800,
                  color: C.warning.withValues(alpha: 0.55))),
        ),
      ],
    );
  }

  Widget _bubble() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xF21A1226),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.accent.withValues(alpha: 0.55)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x77000000), blurRadius: 16, offset: Offset(0, 5)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.mic, size: 16, color: C.warning),
              const SizedBox(width: 8),
              Flexible(
                child: Text(_lines()[_line],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(size: 14, weight: FontWeight.w600, color: C.cream)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 40),
          child: CustomPaint(
            size: const Size(20, 12),
            painter: _PointerPainter(),
          ),
        ),
      ],
    );
  }

  Widget _liveChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xCC1A1226),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: C.red.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: C.red),
          ),
          const SizedBox(width: 6),
          Text(S.t('قبل الماتش', 'Pre-match'),
              style: ts(size: 12, weight: FontWeight.w700, color: C.cream)),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- buttons

  Widget _continueButton() {
    return SizedBox(
      width: 116,
      height: 34,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [C.accentSoft, C.accent],
          ),
          boxShadow: [
            BoxShadow(
                color: C.accent.withValues(alpha: 0.5),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: _continue,
            child: Center(
              child: Text(S.t('متابعة', 'Continue'),
                  style: ts(size: 14, weight: FontWeight.w800, color: C.cream)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _skipButton() {
    return SizedBox(
      width: 84,
      height: 34,
      child: OutlinedButton(
        onPressed: _continue,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: C.cardBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        child: Text(S.t('تخطي', 'Skip'),
            style: ts(size: 13, weight: FontWeight.w700, color: C.muted)),
      ),
    );
  }
}

/// Two pundits drawn in code: head, hair, suit, shirt, tie and shoulders.
class _AnalystPainter extends CustomPainter {
  final bool light;
  final bool mirrored;
  const _AnalystPainter({required this.light, this.mirrored = false});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // soft shadow behind the figure
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.98), width: w * 1.1, height: h * 0.12),
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0x99000000), Colors.transparent],
        ).createShader(
            Rect.fromCenter(center: Offset(cx, h * 0.98), width: w * 1.1, height: h * 0.12)),
    );

    // shoulders and torso
    final torso = Path()
      ..moveTo(w * 0.02, h)
      ..cubicTo(w * 0.06, h * 0.62, w * 0.28, h * 0.50, cx, h * 0.50)
      ..cubicTo(w * 0.72, h * 0.50, w * 0.94, h * 0.62, w * 0.98, h)
      ..close();
    canvas.drawPath(
      torso,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: light
              ? [const Color(0xFFEFE7DA), const Color(0xFFB9AECB)]
              : [const Color(0xFF35244C), const Color(0xFF150E22)],
        ).createShader(Rect.fromLTWH(0, h * 0.45, w, h * 0.55)),
    );

    // suit lapels
    final lapelL = Path()
      ..moveTo(cx - w * 0.05, h * 0.52)
      ..lineTo(cx - w * 0.30, h * 0.66)
      ..lineTo(cx - w * 0.16, h)
      ..lineTo(cx - w * 0.02, h)
      ..close();
    final lapelR = Path()
      ..moveTo(cx + w * 0.05, h * 0.52)
      ..lineTo(cx + w * 0.30, h * 0.66)
      ..lineTo(cx + w * 0.16, h)
      ..lineTo(cx + w * 0.02, h)
      ..close();
    final lapelPaint = Paint()
      ..color = light ? const Color(0xFFD8CEE8) : const Color(0xFF3E2B58);
    canvas.drawPath(lapelL, lapelPaint);
    canvas.drawPath(lapelR, lapelPaint);

    // shirt
    final shirt = Path()
      ..moveTo(cx - w * 0.10, h * 0.55)
      ..lineTo(cx + w * 0.10, h * 0.55)
      ..lineTo(cx + w * 0.05, h)
      ..lineTo(cx - w * 0.05, h)
      ..close();
    canvas.drawPath(
        shirt,
        Paint()
          ..color = light ? const Color(0xFF1A1030) : const Color(0xFFEFE7DA));

    // tie in the club gold
    final tie = Path()
      ..moveTo(cx, h * 0.58)
      ..lineTo(cx + w * 0.035, h * 0.66)
      ..lineTo(cx, h * 0.92)
      ..lineTo(cx - w * 0.035, h * 0.66)
      ..close();
    canvas.drawPath(tie, Paint()..color = C.warning.withValues(alpha: 0.9));

    // neck
    canvas.drawRect(
      Rect.fromCenter(
          center: Offset(cx, h * 0.50), width: w * 0.16, height: h * 0.09),
      Paint()..color = const Color(0xFFB98A66),
    );

    // head
    final headCenter = Offset(cx, h * 0.32);
    final headR = w * 0.20;
    canvas.drawCircle(
      headCenter,
      headR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          colors: [Color(0xFFD3A57F), Color(0xFFA97856)],
        ).createShader(Rect.fromCircle(center: headCenter, radius: headR)),
    );

    // hair
    final hair = Path()
      ..addArc(
        Rect.fromCircle(center: headCenter, radius: headR * 1.02),
        math.pi * 1.05,
        math.pi * 0.9,
      );
    canvas.drawPath(hair, Paint()..color = const Color(0xFF201428));
    canvas.drawPath(
      hair,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF4A3168),
    );

    // eyes
    final eyePaint = Paint()..color = const Color(0xFF2A1B3E);
    canvas.drawCircle(Offset(cx - headR * 0.36, h * 0.31), headR * 0.09, eyePaint);
    canvas.drawCircle(Offset(cx + headR * 0.36, h * 0.31), headR * 0.09, eyePaint);
    canvas.drawLine(
      Offset(cx - headR * 0.16, h * 0.38),
      Offset(cx + headR * 0.16, h * 0.38),
      Paint()
        ..color = const Color(0xFF8A5A3C)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // microphone in the nearer hand
    final micX = mirrored ? w * 0.80 : w * 0.20;
    canvas.drawLine(
      Offset(micX, h * 0.86),
      Offset(micX, h * 0.72),
      Paint()
        ..color = const Color(0xFF6A5A80)
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(
      Offset(micX, h * 0.70),
      3.4,
      Paint()..color = const Color(0xFFD9D2E4),
    );
  }

  @override
  bool shouldRepaint(covariant _AnalystPainter old) =>
      old.light != light || old.mirrored != mirrored;
}

/// Faint pitch markings on the studio screen behind the fixture.
class _ScreenPitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFEFE7DA).withValues(alpha: 0.10);
    final r = Rect.fromLTWH(size.width * 0.05, size.height * 0.08,
        size.width * 0.90, size.height * 0.84);
    canvas.drawRect(r, p);
    canvas.drawLine(Offset(size.width * 0.5, r.top),
        Offset(size.width * 0.5, r.bottom), p);
    canvas.drawCircle(Offset(size.width * 0.5, r.center.dy), r.height * 0.22, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.30, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xF21A1226));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// The curved analysis desk across the front of the stage.
class _DeskPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = Path()
      ..moveTo(0, h * 0.18)
      ..quadraticBezierTo(w * 0.5, -h * 0.10, w, h * 0.18)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3A2752), Color(0xFF140C22)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    final trim = Path()
      ..moveTo(0, h * 0.18)
      ..quadraticBezierTo(w * 0.5, -h * 0.10, w, h * 0.18);
    canvas.drawPath(
      trim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = C.warning.withValues(alpha: 0.75),
    );
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.55), width: w * 0.7, height: h * 0.5),
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF6B4E96).withValues(alpha: 0.35),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.55), width: w * 0.7, height: h * 0.5)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Two conical beams falling from the rig onto the two analysts.
class _SpotlightPainter extends CustomPainter {
  final double leftCx;
  final double rightCx;
  final double headY;
  const _SpotlightPainter(
      {required this.leftCx, required this.rightCx, required this.headY});

  void _beam(Canvas canvas, Size size, double cx) {
    final top = Offset(cx * size.width, 0);
    final halfTop = size.width * 0.012;
    final halfBottom = size.width * 0.085;
    final bottom = size.height * (headY + 0.12);
    final path = Path()
      ..moveTo(top.dx - halfTop, top.dy)
      ..lineTo(top.dx + halfTop, top.dy)
      ..lineTo(cx * size.width + halfBottom, bottom)
      ..lineTo(cx * size.width - halfBottom, bottom)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFF6D6).withValues(alpha: 0.16),
            const Color(0xFFFFF6D6).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, bottom)),
    );
    canvas.drawCircle(top, 5, Paint()..color = const Color(0xFFFFF6D6));
    canvas.drawCircle(
      top,
      size.width * 0.03,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF6D6).withValues(alpha: 0.35),
            Colors.transparent,
          ],
        ).createShader(
            Rect.fromCircle(center: top, radius: size.width * 0.03)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    _beam(canvas, size, leftCx);
    _beam(canvas, size, rightCx);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter old) =>
      old.leftCx != leftCx || old.rightCx != rightCx || old.headY != headY;
}
