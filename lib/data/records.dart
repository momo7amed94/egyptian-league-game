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

// ---------------------------------------------------------------------------
// The league, club by club and as a whole
// ---------------------------------------------------------------------------

class ClubNumbers {
  final int clubId;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  final int yellow;
  final int red;

  /// Runs at the end of the club's season so far.
  final int consecutiveWins;
  final int unbeaten;
  final int consecutiveLosses;

  final int squadSize;
  final int squadValue;

  /// The club's own top scorer, from its goals in the matches it played.
  final String? topScorerId;
  final int topScorerGoals;

  const ClubNumbers({
    required this.clubId,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.yellow,
    required this.red,
    required this.consecutiveWins,
    required this.unbeaten,
    required this.consecutiveLosses,
    required this.squadSize,
    required this.squadValue,
    this.topScorerId,
    this.topScorerGoals = 0,
  });

  int get points => won * 3 + drawn;
  int get goalDifference => goalsFor - goalsAgainst;
  int get averagePlayerValue => squadSize == 0 ? 0 : (squadValue / squadSize).round();
}

/// Every club's own numbers, read from the matches it played.
List<ClubNumbers> clubNumbers(
  List<PlayedMatch> matches, {
  Map<int, int> squadSize = const {},
  Map<int, int> squadValue = const {},
}) {
  final rows = <int, ClubNumbers>{};
  final order = <int, List<PlayedMatch>>{};
  for (final m in matches) {
    order.putIfAbsent(m.homeId, () => []).add(m);
    order.putIfAbsent(m.awayId, () => []).add(m);
  }
  for (final entry in order.entries) {
    final list = List<PlayedMatch>.from(entry.value)
      ..sort((a, b) => a.round.compareTo(b.round));
    var played = 0;
    var won = 0;
    var drawn = 0;
    var lost = 0;
    var gf = 0;
    var ga = 0;
    var yellow = 0;
    var red = 0;
    final clubGoals = <String, int>{};
    final results = <int>[]; // 1 win, 0 draw, -1 loss
    for (final m in list) {
      final isHome = m.homeId == entry.key;
      final mine = isHome ? m.homeGoals : m.awayGoals;
      final theirs = isHome ? m.awayGoals : m.homeGoals;
      played++;
      gf += mine;
      ga += theirs;
      if (mine > theirs) {
        won++;
        results.add(1);
      } else if (mine == theirs) {
        drawn++;
        results.add(0);
      } else {
        lost++;
        results.add(-1);
      }
      for (final n in m.notes) {
        if (n.clubId != entry.key) continue;
        if (n.type == 'yellow') yellow++;
        if (n.type == 'red') red++;
        final id = n.playerId;
        if (n.type == 'goal' && id != null && id.isNotEmpty) {
          clubGoals[id] = (clubGoals[id] ?? 0) + 1;
        }
      }
    }
    var winsRun = 0;
    var unbeatenRun = 0;
    var lossRun = 0;
    for (final r in results.reversed) {
      if (r != 1) break;
      winsRun++;
    }
    for (final r in results.reversed) {
      if (r == -1) break;
      unbeatenRun++;
    }
    for (final r in results.reversed) {
      if (r != -1) break;
      lossRun++;
    }
    String? topId;
    var topGoals = 0;
    for (final e in clubGoals.entries) {
      if (e.value > topGoals) {
        topGoals = e.value;
        topId = e.key;
      }
    }
    rows[entry.key] = ClubNumbers(
      clubId: entry.key,
      played: played,
      won: won,
      drawn: drawn,
      lost: lost,
      goalsFor: gf,
      goalsAgainst: ga,
      yellow: yellow,
      red: red,
      consecutiveWins: winsRun,
      unbeaten: unbeatenRun,
      consecutiveLosses: lossRun,
      squadSize: squadSize[entry.key] ?? 0,
      squadValue: squadValue[entry.key] ?? 0,
      topScorerId: topId,
      topScorerGoals: topGoals,
    );
  }
  final out = rows.values.toList();
  out.sort((a, b) {
    final byPoints = b.points.compareTo(a.points);
    if (byPoints != 0) return byPoints;
    final byGd = b.goalDifference.compareTo(a.goalDifference);
    if (byGd != 0) return byGd;
    return a.clubId.compareTo(b.clubId);
  });
  return out;
}

class LeagueNumbers {
  final int matches;
  final int goals;
  final int yellow;
  final int red;
  final int draws;
  final int homeWins;
  final int awayWins;
  final int transfers;
  final int moneySpent;
  const LeagueNumbers({
    required this.matches,
    required this.goals,
    required this.yellow,
    required this.red,
    required this.draws,
    required this.homeWins,
    required this.awayWins,
    required this.transfers,
    required this.moneySpent,
  });
  double get goalsPerMatch => matches == 0 ? 0 : goals / matches;
  int get averageTransferFee =>
      transfers == 0 ? 0 : (moneySpent / transfers).round();
}

LeagueNumbers leagueNumbersOf(
  List<PlayedMatch> matches, {
  int transfers = 0,
  int moneySpent = 0,
}) {
  var goals = 0;
  var yellow = 0;
  var red = 0;
  var draws = 0;
  var homeWins = 0;
  var awayWins = 0;
  for (final m in matches) {
    goals += m.homeGoals + m.awayGoals;
    if (m.homeGoals > m.awayGoals) {
      homeWins++;
    } else if (m.homeGoals < m.awayGoals) {
      awayWins++;
    } else {
      draws++;
    }
    for (final n in m.notes) {
      if (n.type == 'yellow') yellow++;
      if (n.type == 'red') red++;
    }
  }
  return LeagueNumbers(
    matches: matches.length,
    goals: goals,
    yellow: yellow,
    red: red,
    draws: draws,
    homeWins: homeWins,
    awayWins: awayWins,
    transfers: transfers,
    moneySpent: moneySpent,
  );
}

class ForwardLine {
  final String playerId;
  final int clubId;
  final int goals;
  final int assists;

  /// Assists are only on record for this manager's own players, so a zero for
  /// anybody else means "not on record", never "did not pass".
  final bool assistsKnown;

  const ForwardLine({
    required this.playerId,
    required this.clubId,
    required this.goals,
    required this.assists,
    required this.assistsKnown,
  });

  int get total => goals + assists;
}

/// The best attackers in the league: goals for everyone, assists where the
/// game actually keeps them.
List<ForwardLine> bestForwardsOf(
  List<PlayedMatch> matches, {
  Map<String, int> assists = const {},
  int limit = 100,
}) {
  final scorers = topScorers(matches, limit: 10000);
  final out = <ForwardLine>[
    for (final s in scorers)
      ForwardLine(
        playerId: s.playerId,
        clubId: s.clubId,
        goals: s.goals,
        assists: assists[s.playerId] ?? 0,
        assistsKnown: assists.containsKey(s.playerId),
      ),
  ];
  out.sort((a, b) {
    final byTotal = b.total.compareTo(a.total);
    if (byTotal != 0) return byTotal;
    return b.goals.compareTo(a.goals);
  });
  return out.length > limit ? out.sublist(0, limit) : out;
}
