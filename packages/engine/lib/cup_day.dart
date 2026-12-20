import 'cup_draw.dart';
import 'economy.dart';
import 'cup_settlement.dart';
import 'engine.dart';
import 'round.dart';

const cupChampionPrize = Economy.cupChampionPrize;
const cupAdvanceAwards = Economy.cupAdvanceAwards;

/// Computes an entire deciding cup day from official first-leg results and
/// the current saved teams. Returns a receipt along with the next draw; that
/// receipt must be committed atomically with the deciding match documents.
Map<String, Object> settleCupDay({
  required int stage,
  required int seasonSeed,
  required RoundInput decider,
  required List<MatchResult> results,
  required Map<int, MatchResult> firstLegsByDeciderHome,
  List<int> openingByes = const [],
  Map<int, int> sponsorPerClub = const {},
}) {
  final isFinal = stage == cupAdvanceAwards.length;
  if (stage < 0 ||
      stage > cupAdvanceAwards.length ||
      results.isEmpty ||
      results.length != decider.fixtures.length ||
      isFinal != decider.neutral ||
      (isFinal && results.length != 1) ||
      (stage != 0 && openingByes.isNotEmpty)) {
    throw StateError('Invalid deciding cup day');
  }
  final teams = {
    for (final f in decider.fixtures) ...[f.homeId, f.awayId],
  };
  if (openingByes.toSet().length != openingByes.length ||
      openingByes.any(teams.contains) ||
      (!isFinal && firstLegsByDeciderHome.length != results.length) ||
      (isFinal && firstLegsByDeciderHome.isNotEmpty)) {
    throw StateError('Missing legs or invalid cup byes');
  }
  final receipt = <Map<String, Object>>[];
  final awardByClub = <int, int>{};
  final winners = <int>[];
  for (final r in results) {
    final first = isFinal ? r : firstLegsByDeciderHome[r.homeId];
    if (first == null) throw StateError('Missing official first leg');
    final tie = settleCupTie(
      first: first,
      second: isFinal ? null : r,
      isFinal: isFinal,
      homeAtDecider: decider.clubs[r.homeId]!,
      awayAtDecider: decider.clubs[r.awayId]!,
      seedRound: decider.round,
      winnerPrize: isFinal ? cupChampionPrize : cupAdvanceAwards[stage],
      sponsorPerClub: sponsorPerClub,
    );
    winners.add(tie.winnerId);
    awardByClub.addAll(tie.awardByClub);
    receipt.add({
      'home_id': first.homeId,
      'away_id': first.awayId,
      'home_aggregate': tie.homeAggregate,
      'away_aggregate': tie.awayAggregate,
      'winner_id': tie.winnerId,
      if (tie.shootout != null)
        'penalties_at_decider': [
          tie.shootout!.homeScore,
          tie.shootout!.awayScore,
        ],
    });
  }
  final CupDraw? next = isFinal
      ? null
      : drawCupRound(
          [...winners, ...openingByes],
          seasonSeed: seasonSeed,
          round: stage + 1,
        );
  if (next != null && (next.ties.isEmpty || next.byes.isNotEmpty)) {
    throw StateError('Cup stage did not yield a complete next round');
  }
  return {
    'stage': stage,
    'ties': receipt,
    'award_by_club': awardByClub.map((k, v) => MapEntry('$k', v)),
    if (isFinal) 'champion_id': winners.single,
    if (next != null)
      'next_pairs': [
        for (final (home, away) in next.ties) [home, away],
      ],
  };
}
