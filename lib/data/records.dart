/// The league's numbers: who scored, who was booked, and the marks that will
/// take some beating. Everything is read from the matches that were played —
/// nothing is stored twice and nothing is estimated.

class PlayedMatch {
  final int round;
  final int homeId;
  final int awayId;
  final int homeGoals;
  final int awayGoals;

  /// The match's own events: a goal or a card, with the club and the man.
  final List<MatchNote> notes;
  const PlayedMatch({
    required this.round,
    required this.homeId,
    required this.awayId,
    required this.homeGoals,
    required this.awayGoals,
    this.notes = const [],
  });
}

class MatchNote {
  /// goal | yellow | red
  final String type;
  final int clubId;
  final String? playerId;
  const MatchNote({required this.type, required this.clubId, this.playerId});
}

class ScorerLine {
  final String playerId;
  final int clubId;
  final int goals;
  const ScorerLine({
    required this.playerId,
    required this.clubId,
    required this.goals,
  });
}

class BookedLine {
  final String playerId;
  final int clubId;
  final int yellow;
  final int red;
  const BookedLine({
    required this.playerId,
    required this.clubId,
    required this.yellow,
    required this.red,
  });
}

/// A mark worth remembering: who holds it and what it was.
class LeagueMark {
  /// biggestWin | highestScoring | mostGoals | cleanSheets | topScorer
  final String kind;
  final int clubId;
  final String? playerId;
  final int value;
  final int round;
  const LeagueMark({
    required this.kind,
    required this.clubId,
    required this.value,
    required this.round,
    this.playerId,
  });
}

/// The scorers of the whole league, most goals first. [limit] caps the list.
List<ScorerLine> topScorers(List<PlayedMatch> matches, {int limit = 100}) {
  final goals = <String, int>{};
  final club = <String, int>{};
  for (final m in matches) {
    for (final n in m.notes) {
      if (n.type != 'goal') continue;
      final id = n.playerId;
      if (id == null || id.isEmpty) continue;
      goals[id] = (goals[id] ?? 0) + 1;
      club[id] = n.clubId;
    }
  }
  final rows = [
    for (final e in goals.entries)
      ScorerLine(playerId: e.key, clubId: club[e.key] ?? -1, goals: e.value),
  ];
  rows.sort((a, b) {
    final byGoals = b.goals.compareTo(a.goals);
    if (byGoals != 0) return byGoals;
    return a.playerId.compareTo(b.playerId);
  });
  return rows.length > limit ? rows.sublist(0, limit) : rows;
}

/// Who was booked, most cards first.
List<BookedLine> topBooked(List<PlayedMatch> matches, {int limit = 100}) {
  final yellow = <String, int>{};
  final red = <String, int>{};
  final club = <String, int>{};
  for (final m in matches) {
    for (final n in m.notes) {
      if (n.type != 'yellow' && n.type != 'red') continue;
      final id = n.playerId;
      if (id == null || id.isEmpty) continue;
      club[id] = n.clubId;
      if (n.type == 'yellow') {
        yellow[id] = (yellow[id] ?? 0) + 1;
      } else {
        red[id] = (red[id] ?? 0) + 1;
      }
    }
  }
  final rows = [
    for (final id in {...yellow.keys, ...red.keys})
      BookedLine(
        playerId: id,
        clubId: club[id] ?? -1,
        yellow: yellow[id] ?? 0,
        red: red[id] ?? 0,
      ),
  ];
  rows.sort((a, b) {
    final byTotal = (b.yellow + b.red).compareTo(a.yellow + a.red);
    if (byTotal != 0) return byTotal;
    return a.playerId.compareTo(b.playerId);
  });
  return rows.length > limit ? rows.sublist(0, limit) : rows;
}

/// The marks of the season, each one the best the matches actually produced.
List<LeagueMark> leagueMarksOf(List<PlayedMatch> matches) {
  final out = <LeagueMark>[];
  if (matches.isEmpty) return out;

  PlayedMatch? big;
  var bigGap = -1;
  PlayedMatch? wild;
  var wildGoals = -1;
  PlayedMatch? most;
  var mostGoals = -1;
  for (final m in matches) {
    final gap = (m.homeGoals - m.awayGoals).abs();
    if (gap > bigGap) {
      bigGap = gap;
      big = m;
    }
    final total = m.homeGoals + m.awayGoals;
    if (total > wildGoals) {
      wildGoals = total;
      wild = m;
    }
    final top = m.homeGoals > m.awayGoals ? m.homeGoals : m.awayGoals;
    if (top > mostGoals) {
      mostGoals = top;
      most = m;
    }
  }
  if (big != null && bigGap > 0) {
    final winner = big.homeGoals > big.awayGoals ? big.homeId : big.awayId;
    out.add(
      LeagueMark(
        kind: 'biggestWin',
        clubId: winner,
        value: bigGap,
        round: big.round,
      ),
    );
  }
  if (wild != null) {
    out.add(
      LeagueMark(
        kind: 'highestScoring',
        clubId: wild.homeId,
        value: wildGoals,
        round: wild.round,
      ),
    );
  }
  if (most != null) {
    out.add(
      LeagueMark(
        kind: 'mostGoals',
        clubId: most.homeGoals >= most.awayGoals ? most.homeId : most.awayId,
        value: mostGoals,
        round: most.round,
      ),
    );
  }

  // clean sheets in a row, club by club, in round order
  final byClub = <int, List<PlayedMatch>>{};
  for (final m in matches) {
    byClub.putIfAbsent(m.homeId, () => []).add(m);
    byClub.putIfAbsent(m.awayId, () => []).add(m);
  }
  var bestRun = 0;
  var bestClub = -1;
  var bestRound = 0;
  for (final e in byClub.entries) {
    final list = List<PlayedMatch>.from(e.value)
      ..sort((a, b) => a.round.compareTo(b.round));
    var run = 0;
    for (final m in list) {
      final conceded = m.homeId == e.key ? m.awayGoals : m.homeGoals;
      if (conceded == 0) {
        run++;
        if (run > bestRun) {
          bestRun = run;
          bestClub = e.key;
          bestRound = m.round;
        }
      } else {
        run = 0;
      }
    }
  }
  if (bestRun > 1) {
    out.add(
      LeagueMark(
        kind: 'cleanSheets',
        clubId: bestClub,
        value: bestRun,
        round: bestRound,
      ),
    );
  }

  final scorers = topScorers(matches, limit: 1);
  if (scorers.isNotEmpty && scorers.first.goals > 0) {
    out.add(
      LeagueMark(
        kind: 'topScorer',
        clubId: scorers.first.clubId,
        playerId: scorers.first.playerId,
        value: scorers.first.goals,
        round: matches.last.round,
      ),
    );
  }
  return out;
}
