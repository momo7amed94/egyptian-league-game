import 'package:flutter/material.dart';
import 'package:egypt_engine/engine.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';
import 'match_view_screen.dart';

/// The match being played: the minute, the score as it stands and every event
/// the moment it lands. Falls back to the kick-off clock when the round has
/// not been played yet.
class LiveMatchScreen extends StatelessWidget {
  final Fixture? fixture;
  const LiveMatchScreen({super.key, this.fixture});

  Fixture? _pick(AppState s) {
    if (fixture != null) return fixture;
    final mine = s.myFixture;
    if (mine != null) return mine;
    final played = s.schedule.where((f) => s.results.containsKey(f.id)).toList();
    return played.isEmpty ? null : played.last;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final f = _pick(s);
    final r = f == null ? null : s.resultFor(f);
    if (f != null && r != null) {
      return MatchViewScreen(fixture: f, result: r);
    }
    final left = s.untilKickoff;
    return PageShell(
      current: 'live',
      title: S.t('الماتش المباشر', 'Live match'),
      subtitle: f == null
          ? null
          : S.t('الجولة ${f.round}', 'Round ${f.round}'),
      cards: [
        UiCard(
          CardBox(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _side(s, f?.homeId)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('VS',
                          style: ts(size: 20, weight: FontWeight.w900, color: C.muted)),
                    ),
                    Expanded(child: _side(s, f?.awayId)),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  left.isNegative
                      ? S.t('بدأت', 'Kicked off')
                      : S.t('بعد ${left.inHours} ساعة و${left.inMinutes % 60} دقيقة',
                          'in ${left.inHours} h ${left.inMinutes % 60} m'),
                  style: numStyle(size: 17, weight: FontWeight.w700, color: C.accentSoft),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _side(AppState s, int? id) {
    final c = id == null ? null : s.clubById(id);
    return Column(
      children: [
        ClubBadge(club: c, size: 64),
        const SizedBox(height: 8),
        Text(c?.name(s.arabic) ?? '',
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: ts(size: 16, weight: FontWeight.w700)),
      ],
    );
  }
}
