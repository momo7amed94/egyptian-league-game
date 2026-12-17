import 'dart:math';

import 'engine.dart';

/// A match that runs minute by minute so the manager can change it.
///
/// The season engine (`simulateMatch`) still plays every other fixture in one
/// go. The manager's own match uses this class instead: the clock advances in
/// steps, the bench is real, and up to five substitutions in three windows can
/// be made while the ball is rolling. A substitution changes the eleven on the
/// pitch, which changes the side's rating, which changes the goals it scores
/// and concedes for the rest of the match.

const int subsPerMatch = 5;
const int subWindowsPerMatch = 3;

class LiveTeam {
  final TeamSetup setup;
  final List<PlayerPick> onPitch;
  final List<PlayerPick> bench;
  int goals = 0;
  int subsMade = 0;
  int windowsUsed = 0;
  int? lastSubMinute;

  LiveTeam({
    required this.setup,
    required List<PlayerPick> onPitch,
    required List<PlayerPick> bench,
  })  : onPitch = List<PlayerPick>.of(onPitch),
        bench = List<PlayerPick>.of(bench);

  double get xiRating {
    if (onPitch.isEmpty) return setup.xiRating;
    return onPitch.map((p) => p.rating).reduce((a, b) => a + b) / onPitch.length;
  }

  /// The same tactics and style as the pre-match setup, rated by the eleven
  /// that are actually on the pitch right now.
  TeamSetup get currentSetup => TeamSetup(
        clubId: setup.clubId,
        nameAr: setup.nameAr,
        nameEn: setup.nameEn,
        squadRating: setup.squadRating,
        xiRating: xiRating,
        tactic: setup.tactic,
        press: setup.press,
        styleBonus: setup.styleBonus,
        tackling: setup.tackling,
        human: setup.human,
      );

  int get subsLeft => subsPerMatch - subsMade;
  int get windowsLeft => subWindowsPerMatch - windowsUsed;

  /// A substitution at the minute the last one was made spends no new window.
  bool canSubAt(int minute) {
    if (subsMade >= subsPerMatch) return false;
    if (lastSubMinute == minute) return true;
    return windowsUsed < subWindowsPerMatch;
  }

  bool hasPlayer(String id) => onPitch.any((p) => p.id == id);
  bool hasOnBench(String id) => bench.any((p) => p.id == id);
}

class LiveMatch {
  final Fixture fixture;
  final LiveTeam home;
  final LiveTeam away;
  final double homePitchBoost;
  final int refereeStrictness;

  int minute = 0;
  bool finished = false;
  final List<MatchEvent> events = <MatchEvent>[];
  int homeShots = 0;
  int awayShots = 0;
  int homeOnTarget = 0;
  int awayOnTarget = 0;

  final Random _rng;
  final int _seed;

  LiveMatch({
    required this.fixture,
    required this.home,
    required this.away,
    this.homePitchBoost = 0,
    this.refereeStrictness = 2,
    int? seed,
  })  : _seed = seed ?? matchSeed(fixture.round, fixture.homeId, fixture.awayId),
        _rng = Random(seed ?? matchSeed(fixture.round, fixture.homeId, fixture.awayId)) {
    events.add(const MatchEvent(0, 'kickoff', null, 'انطلاق المباراة', 'Kick off'));
  }

  int get seed => _seed;

  /// Goals per match each side is expected to score right now.
  (double, double) get lambdas {
    final h = home.currentSetup;
    final a = away.currentSetup;
    var hLambda = 1.45 * exp((h.attack * (1 + homePitchBoost) + 3.0 - a.defence) / 32.0);
    var aLambda = 1.22 * exp((a.attack - h.defence) / 32.0);
    hLambda *= (1 + h.styleBonus.clamp(-8.0, 8.0) * 0.022);
    aLambda *= (1 + a.styleBonus.clamp(-8.0, 8.0) * 0.022);
    return (hLambda.clamp(0.08, 5.0), aLambda.clamp(0.06, 4.5));
  }

  /// Plays forward to [to] (1..90) and returns the events of that stretch.
  List<MatchEvent> advanceTo(int to) {
    final target = to.clamp(0, 90);
    final fresh = <MatchEvent>[];
    if (finished) return fresh;
    while (minute < target) {
      minute += 1;
      if (minute == 45) {
        fresh.add(const MatchEvent(45, 'halftime', null, 'نهاية الشوط الأول', 'Half time'));
      }
      final (hLambda, aLambda) = lambdas;
      if (_rng.nextDouble() < hLambda / 90.0) {
        home.goals += 1;
        homeShots += 1;
        homeOnTarget += 1;
        fresh.add(_goalEvent(home, home.setup.clubId));
      } else if (_rng.nextDouble() < aLambda / 90.0) {
        away.goals += 1;
        awayShots += 1;
        awayOnTarget += 1;
        fresh.add(_goalEvent(away, away.setup.clubId));
      } else {
        if (_rng.nextDouble() < hLambda / 40.0) {
          homeShots += 1;
          if (_rng.nextDouble() < 0.45) homeOnTarget += 1;
        }
        if (_rng.nextDouble() < aLambda / 40.0) {
          awayShots += 1;
          if (_rng.nextDouble() < 0.45) awayOnTarget += 1;
        }
        if (_rng.nextDouble() < 0.030) {
          final side = _rng.nextBool() ? home : away;
          fresh.add(_cardEvent(side, 'card', side.setup.clubId));
        }
        if (refereeStrictness >= 3 && _rng.nextDouble() < 0.0015) {
          final side = _rng.nextBool() ? home : away;
          fresh.add(_cardEvent(side, 'red', side.setup.clubId));
        }
      }
    }
    events.addAll(fresh);
    if (minute >= 90 && !finished) {
      finished = true;
      final end = const MatchEvent(90, 'fulltime', null, 'نهاية المباراة', 'Full time');
      events.add(end);
      fresh.add(end);
    }
    return fresh;
  }

  /// Swaps [outId] for [inId] on the side asked for. Returns false when the
  /// substitution is not allowed (no window left, five already used, or the
  /// players are not where the manager thinks they are).
  bool substitute({
    required bool homeSide,
    required String outId,
    required String inId,
  }) {
    final side = homeSide ? home : away;
    if (finished) return false;
    if (!side.canSubAt(minute)) return false;
    final outIdx = side.onPitch.indexWhere((p) => p.id == outId);
    final inIdx = side.bench.indexWhere((p) => p.id == inId);
    if (outIdx < 0 || inIdx < 0) return false;
    final coming = side.bench.removeAt(inIdx);
    final going = side.onPitch[outIdx];
    side.onPitch[outIdx] = coming;
    if (side.lastSubMinute != minute) {
      side.windowsUsed += 1;
      side.lastSubMinute = minute;
    }
    side.subsMade += 1;
    events.add(MatchEvent(
      minute,
      'sub',
      side.setup.clubId,
      'تبديل: ${coming.nameAr} بدل ${going.nameAr}',
      'Substitution: ${coming.nameEn} for ${going.nameEn}',
      playerId: coming.id,
    ));
    return true;
  }

  MatchEvent _goalEvent(LiveTeam side, int clubId) {
    final scorer = _pick(side.onPitch);
    return MatchEvent(
      minute,
      'goal',
      clubId,
      'هدف! ${scorer?.nameAr ?? ''}',
      'Goal! ${scorer?.nameEn ?? ''}',
      playerId: scorer?.id,
    );
  }

  MatchEvent _cardEvent(LiveTeam side, String type, int clubId) {
    final p = _pick(side.onPitch);
    final ar = p?.nameAr ?? '';
    final en = p?.nameEn ?? '';
    return MatchEvent(
      minute,
      type,
      clubId,
      type == 'red' ? 'كارت أحمر لـ$ar' : 'كارت أصفر لـ$ar',
      type == 'red' ? 'Red card for $en' : 'Yellow card for $en',
      playerId: p?.id,
    );
  }

  PlayerPick? _pick(List<PlayerPick> squad) {
    if (squad.isEmpty) return null;
    final weights = <double>[];
    for (final p in squad) {
      var w = 1.0;
      switch (p.group) {
        case 'FWD':
          w = 4.2;
          break;
        case 'MID':
          w = 2.6;
          break;
        case 'DEF':
          w = 0.9;
          break;
        case 'GK':
          w = 0.03;
          break;
      }
      weights.add(w * (p.rating / 60.0));
    }
    final total = weights.fold<double>(0, (a, b) => a + b);
    var t = _rng.nextDouble() * total;
    for (var i = 0; i < weights.length; i++) {
      t -= weights[i];
      if (t <= 0) return squad[i];
    }
    return squad.last;
  }

  int get homeGoals => home.goals;
  int get awayGoals => away.goals;

  MatchResult toResult() {
    final gap = home.xiRating - away.xiRating;
    final hPoss = (50 + gap * 0.9).round().clamp(28, 72);
    final best = (List<PlayerPick> xi) {
      if (xi.isEmpty) return const PlayerPick('', '', '', 'MID', 0);
      final l = List<PlayerPick>.of(xi)..sort((a, b) => b.rating.compareTo(a.rating));
      return l.first;
    };
    final winner = homeGoals >= awayGoals ? home.onPitch : away.onPitch;
    final motm = best(winner);
    final all = List<MatchEvent>.of(events)..sort((a, b) => a.minute.compareTo(b.minute));
    return MatchResult(
      homeId: fixture.homeId,
      awayId: fixture.awayId,
      homeGoals: homeGoals,
      awayGoals: awayGoals,
      homePossession: hPoss,
      homeShots: max(homeShots, homeGoals),
      awayShots: max(awayShots, awayGoals),
      homeOnTarget: max(homeOnTarget, homeGoals).clamp(homeGoals, max(homeShots, homeGoals)),
      awayOnTarget: max(awayOnTarget, awayGoals).clamp(awayGoals, max(awayShots, awayGoals)),
      events: all,
      motmAr: motm.nameAr,
      motmEn: motm.nameEn,
    );
  }
}
