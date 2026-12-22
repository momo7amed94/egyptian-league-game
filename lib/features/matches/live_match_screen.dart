import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/models.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/art.dart';
import '../../main.dart' show demoMode;
import 'match_view_screen.dart';

/// The match being played: a fixed header with the two crests, the score and
/// the minute ring, a top-down pitch with both line-ups, and a vertical event
/// timeline with a commentator beside it.
class LiveMatchScreen extends StatefulWidget {
  final Fixture? fixture;
  const LiveMatchScreen({super.key, this.fixture});

  @override
  State<LiveMatchScreen> createState() => _LiveMatchScreenState();
}

class _LiveMatchScreenState extends State<LiveMatchScreen> {
  int _minute = 0;
  int _speed = 4;
  Timer? _t;
  bool _done = false;

  // ninety minutes in about a minute and a half at 4x
  static const int _msPerMinute = 4200;

  Fixture? _pick(AppState s) {
    if (widget.fixture != null) return widget.fixture;
    final mine = s.myFixture;
    if (mine != null) return mine;
    final played = s.schedule.where((f) => s.results.containsKey(f.id)).toList();
    return played.isEmpty ? null : played.last;
  }

  @override
  void initState() {
    super.initState();
    // demo frames can open the screen part-way through the match
    if (demoMode) {
      final m = int.tryParse(Uri.base.queryParameters['minute'] ?? '');
      if (m != null && m > 0 && m <= 90) _minute = m;
    }
    _start();
  }

  void _start() {
    _t?.cancel();
    _t = Timer.periodic(
        Duration(milliseconds: (_msPerMinute / _speed).round()), (t) {
      if (!mounted) return;
      setState(() {
        if (_minute < 90) {
          _minute++;
        } else {
          _done = true;
          t.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _setSpeed(int s) {
    if (_speed == s) return;
    setState(() => _speed = s);
    if (!_done) _start();
  }

  void _skip() {
    _t?.cancel();
    setState(() {
      _minute = 90;
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final f = _pick(s);
    final r = f == null ? null : s.resultFor(f);
    final home = f == null ? null : s.clubById(f.homeId);
    final away = f == null ? null : s.clubById(f.awayId);
    final feed = r?.events ?? _previewFeed(f, home, away);
    final events = <MatchEvent>[
      for (final e in feed)
        if (e.minute <= _minute) e,
    ];
    final homeGoals = events
        .where((e) => e.type == 'goal' && e.clubId == f?.homeId)
        .length;
    final awayGoals = events
        .where((e) => e.type == 'goal' && e.clubId == f?.awayId)
        .length;

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(s, home, away, homeGoals, awayGoals),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: _pitch(s, home, away)),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            Expanded(child: _timeline(events, r, home, away)),
                            const SizedBox(height: 6),
                            _commentary(events, r, home),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _controls(r, f),
            ],
          ),
        ),
      ),
    );
  }

  /// When the round has not been played yet there is no stored result, so the
  /// screen walks through a preview feed built from the two club names.
  List<MatchEvent> _previewFeed(Fixture? f, Club? home, Club? away) {
    final h = home?.name(AppState.I.arabic) ?? '';
    final a = away?.name(AppState.I.arabic) ?? '';
    final hid = f?.homeId;
    final aid = f?.awayId;
    return [
      MatchEvent(0, 'kickoff', null, 'انطلاق المباراة', 'Kick off'),
      MatchEvent(12, 'chance', hid, '$h بيهدد المرمى من أول فرصة', 'Chance for $h'),
      MatchEvent(23, 'goal', hid, 'هدف! $h بيتقدم', 'Goal for $h'),
      MatchEvent(34, 'card', aid, 'إنذار للاعب من $a', 'Booking for $a'),
      MatchEvent(45, 'halftime', null, 'نهاية الشوط الأول', 'Half time'),
      MatchEvent(58, 'chance', aid, '$a بيرد بهجمة سريعة', 'Chance for $a'),
      MatchEvent(66, 'goal', aid, 'هدف التعادل لـ$a', 'Goal for $a'),
      MatchEvent(74, 'chance', hid, '$h بيضغط من جديد', 'Pressure from $h'),
      MatchEvent(82, 'card', hid, 'إنذار للاعب من $h', 'Booking for $h'),
      MatchEvent(90, 'fulltime', null, 'نهاية المباراة', 'Full time'),
    ];
  }

  // ------------------------------------------------------------- header

  Widget _header(
      AppState s, Club? home, Club? away, int homeGoals, int awayGoals) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 12),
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
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$homeGoals - $awayGoals',
                  style: numStyle(
                      size: 26, weight: FontWeight.w900, color: C.cream)),
              const SizedBox(height: 2),
              _minuteRing(),
            ],
          ),
          Expanded(child: _side(s, away, true)),
        ],
      ),
    );
  }

  Widget _minuteRing() {
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(38, 38),
            painter: _MinuteRingPainter(
              progress: (_minute / 90).clamp(0.0, 1.0),
              color: _done ? C.green : C.warning,
            ),
          ),
          Text("$_minute'",
              style: numStyle(
                  size: 12,
                  weight: FontWeight.w900,
                  color: _done ? C.green : C.cream)),
        ],
      ),
    );
  }

  Widget _side(AppState s, Club? c, bool mirror) {
    final badge = ClubBadge(club: c, size: 34);
    final name = Text(c?.name(s.arabic) ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ts(size: 14, weight: FontWeight.w700, color: C.cream));
    return Row(
      mainAxisAlignment:
          mirror ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: mirror
          ? [badge, const SizedBox(width: 8), Flexible(child: name)]
          : [Flexible(child: name), const SizedBox(width: 8), badge],
    );
  }

  // -------------------------------------------------------------- pitch

  Widget _pitch(AppState s, Club? home, Club? away) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const StadiumBackdrop(),
          LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            final cx = w / 2;
            final pitchTop = h * 0.225;
            final pitchBottom = h * 0.585;
            Offset place(double fx, double fy) {
              final half = w * 0.186 + (w * 0.220) * fy;
              // perspective: the far end is narrower and the tokens smaller
              return Offset(cx + (fx - 0.5) * half * 2,
                  pitchTop + (pitchBottom - pitchTop) * fy);
            }

            final carriers = _formation(true);
            final awayMen = _formation(false);
            final ballOn = carriers[_minute % carriers.length];

            Widget token(List<(double, double)> men, int i, Color tone) {
              final fx = men[i].$1;
              final fy = men[i].$2;
              final p = place(fx, fy);
              final scale = 0.76 + 0.24 * fy;
              final base = math.min(30.0, w * 0.038);
              final d = base * scale;
              final hasBall = identical(men, carriers) && i == _minute % carriers.length;
              return Positioned(
                left: p.dx - d / 2,
                top: p.dy - d / 2,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: d,
                      height: d,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tone,
                        border: Border.all(
                            color: const Color(0xFFEFE7DA).withValues(alpha: 0.85),
                            width: 1.6),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x77000000),
                              blurRadius: 4,
                              offset: Offset(0, 2)),
                        ],
                      ),
                      child: Text('${i + 1}',
                          style: numStyle(
                              size: 10 * scale,
                              weight: FontWeight.w900,
                              color: const Color(0xFF12101A))),
                    ),
                    if (hasBall)
                      Positioned(
                        right: -5,
                        top: -3,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFFFFFF),
                            boxShadow: [
                              BoxShadow(color: Color(0x99000000), blurRadius: 3),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }

            return Stack(
              children: [
                for (var i = 0; i < carriers.length; i++)
                  token(carriers, i, const Color(0xFFF2C230)),
                for (var i = 0; i < awayMen.length; i++)
                  token(awayMen, i, const Color(0xFFB071E8)),
                if (ballOn.$1 < 0) const SizedBox.shrink(),
              ],
            );
          }),
          // live chip
          Positioned(
            top: 6,
            left: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xCC12101A),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: C.red.withValues(alpha: 0.6)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: C.red)),
                  const SizedBox(width: 5),
                  Text(_done ? S.t('انتهت', 'FT') : S.t('مباشر', 'LIVE'),
                      style: ts(
                          size: 11, weight: FontWeight.w800, color: C.cream)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Eleven positions in pitch space: fx across, fy depth (0 far, 1 near).
  List<(double, double)> _formation(bool home) {
    final rows = <(double, List<double>)>[
      (0.06, [0.5]),
      (0.18, [0.18, 0.38, 0.60, 0.80]),
      (0.31, [0.26, 0.50, 0.72]),
      (0.43, [0.30, 0.52, 0.78]),
    ];
    final out = <(double, double)>[];
    for (final row in rows) {
      for (final y in row.$2) {
        out.add((home ? row.$1 : 1 - row.$1, y));
      }
    }
    return out;
  }

  /// A 4-3-3 for the home side on the left, mirrored for the away side.
  List<(double, double)> _dots(bool home) {
    const rows = <(double, List<double>)>[
      (0.05, [0.5]),
      (0.19, [0.14, 0.36, 0.62, 0.84]),
      (0.33, [0.24, 0.48, 0.72]),
      (0.45, [0.14, 0.36, 0.60, 0.82]),
    ];
    final out = <(double, double)>[];
    for (final row in rows) {
      for (final y in row.$2) {
        final x = home ? row.$1 : 1 - row.$1;
        out.add((x * 2 - 1, y * 2 - 1));
      }
    }
    return out;
  }

  // ----------------------------------------------------------- timeline

  Widget _timeline(
      List<MatchEvent> events, MatchResult? r, Club? home, Club? away) {
    final shown = events.reversed.take(30).toList();
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xCC1A1226),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF433F44)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('أحداث الماتش', 'Match events'),
              style: ts(size: 14, weight: FontWeight.w800, color: C.cream)),
          const SizedBox(height: 4),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(
                        _minute == 0
                            ? S.t('الماتش لسه مبدأش', 'Waiting for kick-off')
                            : S.t('مفيش أحداث في الدقايق دي',
                                'No events in these minutes'),
                        style: ts(
                            size: 12, weight: FontWeight.w500, color: C.muted)),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 5),
                    itemBuilder: (context, i) {
                      final e = shown[i];
                      final mine = e.clubId == home?.id;
                      return _eventCard(e, mine, i.isEven);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _eventCard(MatchEvent e, bool mine, bool alignLeft) {
    final tone = switch (e.type) {
      'goal' => C.green,
      'card' => C.red,
      'halftime' || 'fulltime' => C.warning,
      'kickoff' => C.accentSoft,
      _ => C.warning,
    };
    final icon = switch (e.type) {
      'goal' => Icons.sports_soccer,
      'card' => Icons.style,
      'halftime' || 'fulltime' => Icons.flag,
      'kickoff' => Icons.play_arrow,
      _ => Icons.bolt,
    };
    final player = _playerOf(e.playerId);
    final club = e.clubId == null ? null : AppState.I.clubById(e.clubId!);
    final who = player != null
        ? (AppState.I.arabic ? player.ar : player.en)
        : (club?.name(AppState.I.arabic) ?? S.t('الماتش', 'Match'));
    return Align(
      alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2036),
          borderRadius: BorderRadius.circular(10),
          border: Border(
            right: BorderSide(color: tone, width: 3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // player photo, or his initials when the feed has no player
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1A1226),
                border: Border.all(color: tone.withValues(alpha: 0.7), width: 1.4),
              ),
              child: player?.photo != null
                  ? ClipOval(
                      child: Image.asset(player!.photo!,
                          width: 32,
                          height: 32,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _initials(who, tone)),
                    )
                  : _initials(who, tone),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: tone.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: tone.withValues(alpha: 0.55)),
                        ),
                        child: Text("${e.minute}'",
                            style: numStyle(
                                size: 10, weight: FontWeight.w900, color: tone)),
                      ),
                      const SizedBox(width: 5),
                      Icon(icon, size: 12, color: tone),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(who,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(
                                size: 11,
                                weight: FontWeight.w700,
                                color: C.cream)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(e.textAr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                          size: 12, weight: FontWeight.w600, color: C.cream)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _initials(String name, Color tone) {
    final parts = name.trim().split(' ');
    final txt = parts.isEmpty
        ? '?'
        : (parts.length == 1 ? parts.first.characters.first : parts.first.characters.first);
    return Text(txt,
        style: numStyle(size: 13, weight: FontWeight.w900, color: tone));
  }

  Player? _playerOf(String? id) {
    if (id == null) return null;
    final s = AppState.I;
    for (final c in [s.club, s.clubById(_pick(s)?.homeId ?? -1), s.clubById(_pick(s)?.awayId ?? -1)]) {
      if (c == null) continue;
      for (final p in c.players) {
        if (p.id == id) return p;
      }
    }
    return null;
  }

  // -------------------------------------------------------- commentator

  Widget _commentary(List<MatchEvent> events, MatchResult? r, Club? home) {
    final last = events.isEmpty ? null : events.last;
    final line = last != null
        ? last.textAr
        : (r == null
            ? S.t('الماتش بيبدأ حالًا، استعد.', 'Kick-off is moments away.')
            : S.t('الكرة في النص، والفريقين بيحاولوا يفرضوا إيقاعهم.',
                'The ball is in the middle and both sides are finding their rhythm.'));
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      decoration: BoxDecoration(
        color: const Color(0xE61A1226),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: CustomPaint(painter: _CommentatorPainter()),
              ),
              const SizedBox(height: 2),
              Text(S.t('المعلّق', 'Commentator'),
                  style: ts(size: 9, weight: FontWeight.w700, color: C.muted)),
            ],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2036),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(3),
                ),
                border: Border.all(color: C.accent.withValues(alpha: 0.35)),
              ),
              child: Text(line,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(size: 12, weight: FontWeight.w600, color: C.cream)),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ controls

  Widget _controls(MatchResult? r, Fixture? f) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Color(0xCC1A1030),
        border: Border(top: BorderSide(color: C.cardBorder)),
      ),
      child: Row(
        children: [
          for (final sp in [1, 2, 4]) ...[
            _speedChip(sp),
            const SizedBox(width: 6),
          ],
          const Spacer(),
          if (_done && r != null && f != null)
            SizedBox(
              height: 28,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: const LinearGradient(
                      colors: [C.accentSoft, C.accent]),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                            builder: (_) =>
                                MatchViewScreen(fixture: f, result: r))),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Center(
                        child: Text(S.t('الملخص', 'Summary'),
                            style: ts(
                                size: 12,
                                weight: FontWeight.w800,
                                color: C.cream)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
          SizedBox(
            height: 28,
            width: 84,
            child: OutlinedButton(
              onPressed: _done ? null : _skip,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: C.cardBorder),
                shape:
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(S.t('تخطي', 'Skip'),
                  style: ts(size: 12, weight: FontWeight.w700, color: C.muted)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _speedChip(int sp) {
    final on = _speed == sp;
    return GestureDetector(
      onTap: () => _setSpeed(sp),
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? C.accent : const Color(0x33EFE7DA),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: on ? C.accentSoft : const Color(0x33EFE7DA)),
        ),
        child: Text('${sp}x',
            style: numStyle(
                size: 11,
                weight: FontWeight.w900,
                color: on ? C.cream : C.muted)),
      ),
    );
  }
}

class _MinuteRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _MinuteRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0x33EFE7DA));
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _MinuteRingPainter old) =>
      old.progress != progress || old.color != color;
}

/// The pitch seen from above: mown stripes, centre circle, both boxes.
class _PitchTopPainter extends CustomPainter {
  const _PitchTopPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C6E36), Color(0xFF2C8F49)],
        ).createShader(rect),
    );
    const stripes = 9;
    for (var i = 0; i < stripes; i++) {
      if (i.isEven) continue;
      final x0 = size.width * (i / stripes);
      final x1 = size.width * ((i + 1) / stripes);
      canvas.drawRect(Rect.fromLTRB(x0, 0, x1, size.height),
          Paint()..color = const Color(0x12FFFFFF));
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xCCFFFFFF);
    final inset = Rect.fromLTWH(size.width * 0.03, size.height * 0.05,
        size.width * 0.94, size.height * 0.90);
    canvas.drawRect(inset, line);
    canvas.drawLine(Offset(size.width * 0.5, inset.top),
        Offset(size.width * 0.5, inset.bottom), line);
    canvas.drawCircle(
        Offset(size.width * 0.5, inset.center.dy), inset.height * 0.16, line);
    // both penalty boxes
    canvas.drawRect(
      Rect.fromLTRB(inset.left, inset.center.dy - inset.height * 0.22,
          inset.left + inset.width * 0.14, inset.center.dy + inset.height * 0.22),
      line,
    );
    canvas.drawRect(
      Rect.fromLTRB(inset.right - inset.width * 0.14,
          inset.center.dy - inset.height * 0.22, inset.right,
          inset.center.dy + inset.height * 0.22),
      line,
    );
    // goals
    canvas.drawRect(
      Rect.fromLTRB(inset.left - 3, inset.center.dy - inset.height * 0.08,
          inset.left, inset.center.dy + inset.height * 0.08),
      Paint()..color = const Color(0xCCFFFFFF),
    );
    canvas.drawRect(
      Rect.fromLTRB(inset.right, inset.center.dy - inset.height * 0.08,
          inset.right + 3, inset.center.dy + inset.height * 0.08),
      Paint()..color = const Color(0xCCFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// A small commentator bust drawn in code for the commentary strip.
class _CommentatorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h / 2);
    canvas.drawCircle(c, w / 2, Paint()..color = const Color(0xFF2A2036));
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.38),
      w * 0.17,
      Paint()..color = const Color(0xFFD3A57F),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.5, h * 0.38), radius: w * 0.18),
      math.pi * 1.05,
      math.pi * 0.9,
      true,
      Paint()..color = const Color(0xFF201428),
    );
    final body = Path()
      ..moveTo(w * 0.16, h)
      ..quadraticBezierTo(w * 0.5, h * 0.52, w * 0.84, h)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFF68299E));
    // headset mic
    canvas.drawLine(Offset(w * 0.34, h * 0.42), Offset(w * 0.40, h * 0.60),
        Paint()
          ..color = const Color(0xFFEFE7DA)
          ..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
