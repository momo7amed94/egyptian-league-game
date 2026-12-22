import 'dart:async';
import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/art.dart';
import 'live_match_screen.dart';

/// The pre-match studio: two analysts on a curved stage in front of the big
/// screen, the round and the fixture in the header, and the commentary bubble
/// that walks through a few lines before the match starts.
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
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => LiveMatchScreen(fixture: f)));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final f = _pick(s);
    final home = f == null ? null : s.clubById(f.homeId);
    final away = f == null ? null : s.clubById(f.awayId);
    final round = f?.round ?? s.currentRound;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(s, home, away, round),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: _stage()),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 4,
                      child: Center(child: _bubble()),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 8,
                      child: Center(child: _continueButton()),
                    ),
                    Positioned(left: 10, bottom: 8, child: _skipButton()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(AppState s, Club? home, Club? away, int round) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B1030), Color(0xFF0D0918)],
        ),
        border: Border(bottom: BorderSide(color: C.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(child: _side(s, home, false)),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(S.t('الجولة $round', 'Round $round'),
                  style: ts(size: 12, weight: FontWeight.w600, color: C.muted)),
              Text('VS',
                  style: numStyle(
                      size: 32, weight: FontWeight.w900, color: C.warning)),
            ],
          ),
          Expanded(child: _side(s, away, true)),
        ],
      ),
    );
  }

  Widget _side(AppState s, Club? c, bool mirror) {
    final badge = ClubBadge(club: c, size: 53);
    final texts = Column(
      crossAxisAlignment:
          mirror ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(c?.name(s.arabic) ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(size: 16, weight: FontWeight.w800, color: C.cream)),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: C.surface2,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: C.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [C.accentSoft, C.accent]),
                ),
                child: Text('M',
                    style: numStyle(
                        size: 9, weight: FontWeight.w900, color: C.cream)),
              ),
              const SizedBox(width: 4),
              Text(S.t('مدير الفريق', 'Manager'),
                  style: ts(size: 10, weight: FontWeight.w600, color: C.muted)),
            ],
          ),
        ),
      ],
    );
    return Row(
      mainAxisAlignment:
          mirror ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: mirror
          ? [badge, const SizedBox(width: 8), Flexible(child: texts)]
          : [Flexible(child: texts), const SizedBox(width: 8), badge],
    );
  }

  Widget _stage() {
    return LayoutBuilder(builder: (context, box) {
      final screenW = box.maxWidth * 0.46;
      final screenH = box.maxHeight * 0.58;
      return Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: box.maxHeight * 0.42,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1A1226), Color(0xFF0B0714)],
                ),
              ),
            ),
          ),
          Positioned(
            top: box.maxHeight * 0.30,
            child: Container(
              width: screenW,
              height: screenH,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: C.accent.withValues(alpha: 0.5), width: 2),
                boxShadow: [
                  BoxShadow(
                      color: C.accent.withValues(alpha: 0.35),
                      blurRadius: 26,
                      offset: const Offset(0, 6)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const StadiumBackdrop(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF000000).withValues(alpha: 0.35),
                          const Color(0xFF000000).withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Text(S.t('استوديو التحليل', 'Match studio'),
                        style: ts(
                            size: 15, weight: FontWeight.w800, color: C.cream)),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: box.maxWidth * 0.13,
            bottom: box.maxHeight * 0.06,
            child: _analyst(C.accentSoft),
          ),
          Positioned(
            right: box.maxWidth * 0.13,
            bottom: box.maxHeight * 0.06,
            child: _analyst(C.warning),
          ),
        ],
      );
    });
  }

  Widget _analyst(Color tint) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [tint.withValues(alpha: 0.9), tint.withValues(alpha: 0.35)],
            ),
            border: Border.all(color: C.cream.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                  color: tint.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 3)),
            ],
          ),
          child: const Icon(Icons.person, size: 20, color: C.cream),
        ),
        Container(
          width: 44,
          height: 46,
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [tint.withValues(alpha: 0.55), tint.withValues(alpha: 0.18)],
            ),
            border: Border.all(color: tint.withValues(alpha: 0.35)),
          ),
        ),
      ],
    );
  }

  Widget _bubble() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420, maxHeight: 44),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xE61A1226),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.accent.withValues(alpha: 0.45)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 4)),
          ],
        ),
        child: Text(_lines()[_line],
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: ts(size: 14, weight: FontWeight.w600, color: C.cream)),
      ),
    );
  }

  Widget _continueButton() {
    return SizedBox(
      width: 110,
      height: 29,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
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
            borderRadius: BorderRadius.circular(8),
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
      width: 81,
      height: 26,
      child: OutlinedButton(
        onPressed: _continue,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: C.cardBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(S.t('تخطي', 'Skip'),
            style: ts(size: 12, weight: FontWeight.w700, color: C.muted)),
      ),
    );
  }
}
