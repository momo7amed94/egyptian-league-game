import 'engine.dart';
import 'round.dart';

/// Result and budget deltas for a completed cup tie. A caller can put both
/// into one create-only settlement; this function never writes a balance.
class CupSettlement {
  final int homeAggregate;
  final int awayAggregate;
  final int winnerId;
  final ExtraTimeResult? extraTime;
  final ShootoutResult? shootout;
  final Map<int, int> awardByClub;

  const CupSettlement({
    required this.homeAggregate,
    required this.awayAggregate,
    required this.winnerId,
    required this.extraTime,
    required this.shootout,
    required this.awardByClub,
  });
}

/// Resolves a knockout tie from server-recorded legs. [first] identifies the
/// first-leg home side; [second] must reverse the sides. Single-leg finals
/// receive no second match. Extra time and penalties use the final leg's teams.
CupSettlement settleCupTie({
  required MatchResult first,
  MatchResult? second,
  required bool isFinal,
  required ClubRoundInput homeAtDecider,
  required ClubRoundInput awayAtDecider,
  required int seedRound,
  required int winnerPrize,
  Map<int, int> sponsorPerClub = const {},
  double homeFatigue = 0,
  double awayFatigue = 0,
  double homeMorale = 1,
  double awayMorale = 1,
}) {
  final homeId = first.homeId;
  final awayId = first.awayId;
  if (homeId == awayId ||
      winnerPrize < 0 ||
      isFinal != (second == null) ||
      (second != null &&
          (second.homeId != awayId || second.awayId != homeId))) {
    throw ArgumentError('Cup legs do not match the tie');
  }
  final decider = second ?? first;
  if (homeAtDecider.clubId != decider.homeId ||
      awayAtDecider.clubId != decider.awayId ||
      homeAtDecider.setup.clubId != decider.homeId ||
      awayAtDecider.setup.clubId != decider.awayId ||
      homeAtDecider.squad.length != 11 ||
      awayAtDecider.squad.length != 11) {
    throw ArgumentError('Cup decider needs both saved elevens');
  }
  var hg = first.homeGoals + (second?.awayGoals ?? 0);
  var ag = first.awayGoals + (second?.homeGoals ?? 0);
  ExtraTimeResult? extra;
  ShootoutResult? pens;
  if (hg == ag) {
    extra = playExtraTime(
      home: homeAtDecider.setup,
      away: awayAtDecider.setup,
      round: seedRound,
      homeFatigue: homeFatigue,
      awayFatigue: awayFatigue,
      neutral: isFinal,
    );
    hg += second == null ? extra.homeGoals : extra.awayGoals;
    ag += second == null ? extra.awayGoals : extra.homeGoals;
    if (hg == ag) {
      pens = penaltyShootout(
        homeSquad: homeAtDecider.squad,
        awaySquad: awayAtDecider.squad,
        homeMorale: homeMorale,
        awayMorale: awayMorale,
        seed: matchSeed(seedRound, decider.homeId, decider.awayId),
      );
    }
  }
  final winner = pens == null
      ? (hg > ag ? homeId : awayId)
      : (pens.homeScore > pens.awayScore ? decider.homeId : decider.awayId);
  final awards = <int, int>{homeId: 0, awayId: 0};
  if (isFinal) {
    for (final id in awards.keys.toList()) {
      final sponsorship = sponsorPerClub[id] ?? 0;
      if (sponsorship < 0) throw ArgumentError('Negative sponsorship');
      awards[id] = (sponsorship / 2).round();
    }
  }
  awards[winner] = awards[winner]! + winnerPrize;
  return CupSettlement(
    homeAggregate: hg,
    awayAggregate: ag,
    winnerId: winner,
    extraTime: extra,
    shootout: pens,
    awardByClub: Map.unmodifiable(awards),
  );
}
