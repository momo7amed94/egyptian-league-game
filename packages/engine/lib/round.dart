import 'engine.dart';

/// One round of the league, computed with no UI, no device and no clock.
///
/// This is the entry point a server calls: hand it every club's saved setup
/// and squad, the referee for the round, and it returns the results. The same
/// inputs always produce the same results, so the server, a test and a replay
/// all agree.
class ClubRoundInput {
  final int clubId;
  final TeamSetup setup;
  final List<PlayerPick> squad;
  final List<PlayerPick> bench;
  /// Home advantage from the stadium's pitch level, 0 .. 0.06.
  final double pitchBoost;

  const ClubRoundInput({
    required this.clubId,
    required this.setup,
    required this.squad,
    this.bench = const [],
    this.pitchBoost = 0,
  });
}

class RoundInput {
  final int round;
  final List<Fixture> fixtures;
  final Map<int, ClubRoundInput> clubs;
  /// 0 lenient .. 4 strict.
  final int refereeStrictness;
  final bool neutral;

  const RoundInput({
    required this.round,
    required this.fixtures,
    required this.clubs,
    this.refereeStrictness = 2,
    this.neutral = false,
  });
}

/// Simulates every fixture of one round. Fixtures whose clubs are missing from
/// [RoundInput.clubs] are skipped rather than guessed.
List<MatchResult> simulateRound(RoundInput input) {
  final out = <MatchResult>[];
  for (final f in input.fixtures) {
    final home = input.clubs[f.homeId];
    final away = input.clubs[f.awayId];
    if (home == null || away == null) continue;
    out.add(simulateMatch(
      home: home.setup,
      away: away.setup,
      round: input.round,
      homeSquad: home.squad,
      awaySquad: away.squad,
      homeBench: home.bench,
      awayBench: away.bench,
      refereeStrictness: input.refereeStrictness,
      homePitchBoost: home.pitchBoost,
      neutral: input.neutral,
    ));
  }
  return out;
}

/// A stable score for a result, so a server can compare two computations of
/// the same round without shipping the whole event list around.
String resultFingerprint(MatchResult r) =>
    '${r.homeId}:${r.awayId}:${r.homeGoals}-${r.awayGoals}'
    ':${r.homePossession}:${r.homeShots}:${r.awayShots}'
    ':${r.events.length}';
