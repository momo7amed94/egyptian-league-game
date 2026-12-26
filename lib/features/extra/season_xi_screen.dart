import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// «لاعيبة الموسم»: the eleven best ratings in the league, laid out on a
/// 4-3-3 the way the pitch itself is drawn — one keeper, four at the back,
/// three in the middle, three up front. Each line takes its own highest
/// ratings; a tie goes to the man with more goals.
class SeasonXiScreen extends StatelessWidget {
  const SeasonXiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final xi = _eleven(s);
    if (xi.isEmpty) {
      return PageShell(
        current: 'seasonxi',
        title: S.t('لاعيبة الموسم', 'Season XI'),
        body: Center(
          child: Text(S.t('لسه مفيش لاعيبة', 'No players yet'),
              style: ts(size: 16, weight: FontWeight.w600, color: C.muted)),
        ),
      );
    }
    return PageShell(
      current: 'seasonxi',
      title: S.t('لاعيبة الموسم', 'Season XI'),
      subtitle: S.t('أعلى 11 تقييم في الدوري', 'The league’s eleven best ratings'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > 700;
            final side = wide
                ? (box.maxWidth * 0.42).clamp(320.0, 470.0)
                : box.maxWidth * 0.46;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _Pitch(picks: xi)),
                const SizedBox(width: 12),
                SizedBox(width: side, child: _Ranking(picks: xi)),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The eleven: each line of the 4-3-3 takes its own highest ratings.
  static List<_Pick> _eleven(AppState s) {
    final all = <_Pick>[];
    for (final c in s.clubs) {
      for (final p in c.players) {
        all.add(_Pick(p, c));
      }
    }
    final goals = <String, int>{
      for (final row in s.leagueTopScorers) row.playerId: row.goals,
    };
    int cmp(_Pick a, _Pick b) {
      final byRating = (b.p.rating ?? 0).compareTo(a.p.rating ?? 0);
      if (byRating != 0) return byRating;
      final byGoals =
          (goals[b.p.id] ?? 0).compareTo(goals[a.p.id] ?? 0);
      if (byGoals != 0) return byGoals;
      return a.p.id.compareTo(b.p.id);
    }

    List<_Pick> line(String grp, int n) {
      final list = all.where((e) => e.p.grp == grp).toList()..sort(cmp);
      return list.length > n ? list.sublist(0, n) : list;
    }

    return [
      ...line('GK', 1),
      ...line('DEF', 4),
      ...line('MID', 3),
      ...line('FWD', 3),
    ];
  }
}

class _Pick {
  final Player p;
  final Club c;
  const _Pick(this.p, this.c);
}

/// The pitch: drawn in code with the app's own colours — the ground line, the
/// halfway line and the centre circle, and nothing else.
class _Pitch extends StatelessWidget {
  final List<_Pick> picks;
  const _Pitch({required this.picks});

  @override
  Widget build(BuildContext context) {
    final gk = picks.where((e) => e.p.grp == 'GK').toList();
    final def = picks.where((e) => e.p.grp == 'DEF').toList();
    final mid = picks.where((e) => e.p.grp == 'MID').toList();
    final fwd = picks.where((e) => e.p.grp == 'FWD').toList();
    return CardBox(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, box) {
          final h = box.maxHeight;
          final avatar = (h / 4 - 34).clamp(26.0, 56.0);
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _PitchLines()),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 14),
                  child: Row(
                    children: [
                      Expanded(child: _column(gk, avatar)),
                      Expanded(child: _column(def, avatar)),
                      Expanded(child: _column(mid, avatar)),
                      Expanded(child: _column(fwd, avatar)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _column(List<_Pick> line, double avatar) => Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [for (final e in line) _node(e, avatar)],
      );

  Widget _node(_Pick e, double avatar) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              PlayerAvatar(player: e.p, size: avatar),
              PositionedDirectional(
                bottom: -3,
                end: -5,
                child: _ratingTag(e.p.rating),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            AppState.I.arabic ? e.p.ar : e.p.en,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Almarai',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: C.cream,
              height: 1.08,
            ),
          ),
        ],
        ),
      );

  Widget _ratingTag(int? rating) {
    final col = ratingColor(rating);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: col, width: 1.2),
      ),
      child: Text('${rating ?? 0}',
          style: numStyle(size: 15, weight: FontWeight.w800, color: col)
              .copyWith(height: 1.0)),
    );
  }
}

class _PitchLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = C.cream.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
        const Radius.circular(10),
      ),
      line,
    );
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawLine(Offset(c.dx, 2), Offset(c.dx, size.height - 2), line);
    canvas.drawCircle(c, size.height * 0.10, line);
    canvas.drawCircle(
      c,
      2.6,
      Paint()..color = C.cream.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The eleven again, in rating order: name, club, position, rating.
class _Ranking extends StatelessWidget {
  final List<_Pick> picks;
  const _Ranking({required this.picks});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final rows = List<_Pick>.from(picks)
      ..sort((a, b) => (b.p.rating ?? 0).compareTo(a.p.rating ?? 0));
    return CardBox(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: CardHead(S.t('الترتيب بالتقييم', 'Ranked by rating')),
          ),
          Expanded(
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [C.cream, C.cream, Colors.transparent],
                stops: [0.0, 0.94, 1.0],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: rows.length,
                itemBuilder: (context, i) => _row(s, i + 1, rows[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(AppState s, int rank, _Pick e) {
    final mine = e.c.id == s.club?.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: mine ? C.accentDeep.withValues(alpha: 0.55) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            child: Text('$rank',
                textAlign: TextAlign.center,
                style: numStyle(size: 15, weight: FontWeight.w800,
                    color: rank <= 3 ? C.badgeText : C.faint)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.arabic ? e.p.ar : e.p.en,
                    style: ts(size: 15, weight: FontWeight.w600, height: 1.08)),

              ],
            ),
          ),
          const SizedBox(width: 4),
          Text('${e.p.rating ?? 0}',
              style: numStyle(
                  size: 15,
                  weight: FontWeight.w800,
                  color: ratingColor(e.p.rating))),
        ],
      ),
    );
  }
}
