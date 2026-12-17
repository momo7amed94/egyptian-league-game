import 'dart:math';

/// Deterministic season engine.
///
/// Every number here is derived from club strength, the chosen lineup,
/// tactics and a fixed seed, so the same inputs produce the same match on
/// every device. No server function is involved.

class TeamSetup {
  final int clubId;
  final String nameAr;
  final String nameEn;
  final double squadRating;
  final double xiRating;
  final String tactic; // defensive | balanced | attacking
  final String press; // low | mid | high
  final double styleBonus; // formation/style fit, roughly -2..+2
  final int tackling; // 0 careful .. 3 reckless
  final bool human;

  const TeamSetup({
    required this.clubId,
    required this.nameAr,
    required this.nameEn,
    required this.squadRating,
    required this.xiRating,
    this.tactic = 'balanced',
    this.press = 'mid',
    this.styleBonus = 0,
    this.tackling = 1,
    this.human = false,
  });

  double get attack {
    var a = xiRating;
    if (tactic == 'attacking') a += 4.0;
    if (tactic == 'defensive') a -= 3.5;
    if (press == 'high') a += 1.4;
    a += styleBonus.clamp(-8.0, 8.0);
    return a;
  }

  double get defence {
    var d = xiRating;
    if (tactic == 'defensive') d += 4.0;
    if (tactic == 'attacking') d -= 3.5;
    if (press == 'high') d -= 1.2;
    if (press == 'low') d += 1.2;
    d += styleBonus.clamp(-8.0, 8.0);
    return d;
  }
}

class MatchEvent {
  final int minute;
  final String type; // kickoff | goal | card | chance | halftime | fulltime
  final int? clubId;
  final String textAr;
  final String textEn;
  final String? playerId; // who it happened to, when the engine knows
  const MatchEvent(this.minute, this.type, this.clubId, this.textAr, this.textEn,
      {this.playerId});
}

class MatchResult {
  final int homeId;
  final int awayId;
  final int homeGoals;
  final int awayGoals;
  final int homePossession;
  final int homeShots;
  final int awayShots;
  final int homeOnTarget;
  final int awayOnTarget;
  final List<MatchEvent> events;
  final String motmAr;
  final String motmEn;

  const MatchResult({
    required this.homeId,
    required this.awayId,
    required this.homeGoals,
    required this.awayGoals,
    required this.homePossession,
    required this.homeShots,
    required this.awayShots,
    required this.homeOnTarget,
    required this.awayOnTarget,
    required this.events,
    required this.motmAr,
    required this.motmEn,
  });

  bool get homeWin => homeGoals > awayGoals;
  bool get draw => homeGoals == awayGoals;
}

class Fixture {
  final int round;
  final int homeId;
  final int awayId;
  const Fixture(this.round, this.homeId, this.awayId);

  String get id => '${round}_${homeId}_$awayId';
}

/// Round-robin: every club meets every other club once (21 rounds for 21 clubs).
List<Fixture> generateSchedule(List<int> clubIds, {int seed = 20262027}) {
  final ids = List<int>.from(clubIds);
  if (ids.length.isOdd) ids.add(-1);
  final n = ids.length;
  final rounds = n - 1;
  final half = n ~/ 2;
  final rotation = List<int>.from(ids);
  final out = <Fixture>[];
  final rnd = Random(seed);
  for (var r = 0; r < rounds; r++) {
    for (var i = 0; i < half; i++) {
      final a = rotation[i];
      final b = rotation[n - 1 - i];
      if (a == -1 || b == -1) continue;
      final flip = (r + i).isEven;
      out.add(Fixture(r + 1, flip ? a : b, flip ? b : a));
    }
    final last = rotation.removeLast();
    rotation.insert(1, last);
  }
  // second half of the table gets the reversed fixture in later seasons
  if (rnd.nextInt(2) == 0) {
    return out;
  }
  return out;
}

/// Double round robin inside a group: every pair meets home and away.
List<Fixture> generateDoubleSchedule(List<int> clubIds, {int seed = 20262027}) {
  final first = generateSchedule(clubIds, seed: seed);
  final rounds = first.isEmpty ? 0 : first.map((f) => f.round).reduce((a, b) => a > b ? a : b);
  final out = <Fixture>[...first];
  for (final f in first) {
    out.add(Fixture(f.round + rounds, f.awayId, f.homeId));
  }
  return out;
}

List<Fixture> roundFixtures(List<Fixture> all, int round) =>
    all.where((f) => f.round == round).toList();

int matchSeed(int round, int homeId, int awayId) {
  var h = 0x1f3a5c7;
  h = (h * 31 + round) & 0x7fffffff;
  h = (h * 31 + homeId) & 0x7fffffff;
  h = (h * 31 + awayId) & 0x7fffffff;
  h = (h * 31 + 20262027) & 0x7fffffff;
  return h;
}

int _poisson(Random r, double lambda) {
  final l = exp(-lambda);
  var k = 0;
  var p = 1.0;
  do {
    k++;
    p *= r.nextDouble();
  } while (p > l && k < 12);
  return k - 1;
}

class PlayerPick {
  final String id;
  final String nameAr;
  final String nameEn;
  final String group;
  final int rating;
  const PlayerPick(this.id, this.nameAr, this.nameEn, this.group, this.rating);
}

MatchResult simulateMatch({
  required TeamSetup home,
  required TeamSetup away,
  required int round,
  required List<PlayerPick> homeSquad,
  required List<PlayerPick> awaySquad,
  int refereeStrictness = 2, // 0 lenient .. 4 strict
  double homePitchBoost = 0, // 0 .. 0.06 from the stadium pitch level
}) {
  final seed = matchSeed(round, home.clubId, away.clubId);
  final r = Random(seed);

  final homeEdge = 3.0;
  // "off day": one side in ten turns up 1.5 points worse than its rating
  final hOff = r.nextDouble() < 0.10 ? 1.5 : 0.0;
  final aOff = r.nextDouble() < 0.10 ? 1.5 : 0.0;
  final hAtt = (home.attack - hOff) * (1 + homePitchBoost) + homeEdge;
  final aAtt = away.attack - aOff;

  // Strength is the boss. Expected goals grow exponentially with the rating
  // gap, so a much stronger side really does dominate (OSM-like), while the
  // weaker side always keeps a small chance. One rating point is worth
  // about 0.083 of a goal around the middle of the range.
  var hLambda = 1.45 * exp((hAtt - (away.defence + aOff)) / 32.0);
  var aLambda = 1.22 * exp((aAtt - (home.defence + hOff)) / 32.0);
  // a well-built tactic is worth a good chunk on top of the rating points
  hLambda *= (1 + home.styleBonus.clamp(-8.0, 8.0) * 0.022);
  aLambda *= (1 + away.styleBonus.clamp(-8.0, 8.0) * 0.022);
  hLambda = hLambda.clamp(0.08, 5.0).toDouble();
  aLambda = aLambda.clamp(0.06, 4.5).toDouble();

  // Cards are decided first: a sending off changes the rest of the match.
  final tackleCards = (home.tackling + away.tackling) ~/ 2; // 0..3
  final strictness = refereeStrictness.clamp(0, 4);
  var cards = 1 +
      r.nextInt(2) +
      (home.press == 'high' ? 1 : 0) +
      (away.press == 'high' ? 1 : 0) +
      tackleCards +
      strictness;
  cards = cards.clamp(0, 7);
  final redRisk = (home.tackling == 3 ? 1 : 0) + (away.tackling == 3 ? 1 : 0);
  final sendOff = strictness >= 3 ? redRisk : 0;
  var homeReds = 0;
  var awayReds = 0;
  for (var i = 0; i < sendOff; i++) {
    final homeRed = i.isEven ? home.tackling == 3 : away.tackling == 3;
    if (homeRed) {
      homeReds++;
    } else {
      awayReds++;
    }
  }
  // ten men: the side that lost a man attacks less and defends worse
  if (homeReds > 0) {
    hLambda *= pow(0.86, homeReds);
    aLambda *= pow(1.14, homeReds);
  }
  if (awayReds > 0) {
    aLambda *= pow(0.86, awayReds);
    hLambda *= pow(1.14, awayReds);
  }
  hLambda = hLambda.clamp(0.06, 5.5).toDouble();
  aLambda = aLambda.clamp(0.05, 5.0).toDouble();

  var hg = _poisson(r, hLambda);
  var ag = _poisson(r, aLambda);

  // possession follows the strength gap, then shots follow possession
  final gap = (home.xiRating - away.xiRating);
  var hPoss = (50 + gap * 0.9 + (home.tactic == 'attacking' ? 3 : 0) - (away.tactic == 'defensive' ? 2 : 0))
      .round()
      .clamp(28, 72);
  final hShots = (6 + hPoss / 6.2 + hg * 1.4 + r.nextInt(4)).round();
  final aShots = (6 + (100 - hPoss) / 6.2 + ag * 1.4 + r.nextInt(4)).round();
  final hOnTarget = (hg + 1 + r.nextInt(4)).clamp(hg, hShots);
  final aOnTarget = (ag + 1 + r.nextInt(4)).clamp(ag, aShots);

  final events = <MatchEvent>[
    const MatchEvent(0, 'kickoff', null, 'انطلاق المباراة', 'Kick off'),
  ];

  String pickScorer(List<PlayerPick> squad) {
    if (squad.isEmpty) return '';
    final weights = <double>[];
    for (final p in squad) {
      var w = 1.0;
      switch (p.group) {
        case 'FWD':
          w = 5.0;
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
      w *= (p.rating / 60.0);
      weights.add(w);
    }
    final total = weights.fold<double>(0, (a, b) => a + b);
    var t = r.nextDouble() * total;
    for (var i = 0; i < weights.length; i++) {
      t -= weights[i];
      if (t <= 0) return squad[i].nameAr;
    }
    return squad.first.nameAr;
  }

  PlayerPick? pickScorerPick(List<PlayerPick> squad, Random r) {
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
      w *= (p.rating / 60.0);
      weights.add(w);
    }
    final total = weights.fold<double>(0, (a, b) => a + b);
    var t = r.nextDouble() * total;
    for (var i = 0; i < weights.length; i++) {
      t -= weights[i];
      if (t <= 0) return squad[i];
    }
    return squad.first;
  }

  String pickScorerEn(List<PlayerPick> squad, String ar) {
    for (final p in squad) {
      if (p.nameAr == ar) return p.nameEn;
    }
    return squad.isEmpty ? '' : squad.first.nameEn;
  }

  final goalMinutes = <int>{};
  while (goalMinutes.length < hg + ag) {
    goalMinutes.add(1 + r.nextInt(90));
  }
  final sorted = goalMinutes.toList()..sort();
  var usedHome = 0;
  var usedAway = 0;
  for (final m in sorted) {
    final homeGoal = usedHome < hg && (usedAway >= ag || r.nextBool());
    final squad = homeGoal ? homeSquad : awaySquad;
    final scorer = pickScorerPick(squad, r);
    final ar = scorer?.nameAr ?? pickScorer(squad);
    final en = scorer?.nameEn ?? pickScorerEn(squad, ar);
    if (homeGoal) {
      usedHome++;
    } else {
      usedAway++;
    }
    events.add(MatchEvent(
      m,
      'goal',
      homeGoal ? home.clubId : away.clubId,
      'هدف! $ar',
      'Goal! $en',
      playerId: scorer?.id,
    ));
  }

  for (var i = 0; i < cards; i++) {
    final homeCard = r.nextBool();
    final squad = homeCard ? homeSquad : awaySquad;
    final booked = pickScorerPick(squad, r);
    final ar = booked?.nameAr ?? pickScorer(squad);
    events.add(MatchEvent(
      1 + r.nextInt(90),
      'card',
      homeCard ? home.clubId : away.clubId,
      'كارت أصفر لـ$ar',
      'Yellow card for ${booked?.nameEn ?? pickScorerEn(squad, ar)}',
      playerId: booked?.id,
    ));
  }

  for (var i = 0; i < sendOff; i++) {
    final homeRed = i.isEven ? home.tackling == 3 : away.tackling == 3;
    final squad = homeRed ? homeSquad : awaySquad;
    final sent = pickScorerPick(squad, r);
    final ar = sent?.nameAr ?? pickScorer(squad);
    events.add(MatchEvent(
      20 + r.nextInt(70),
      'red',
      homeRed ? home.clubId : away.clubId,
      'كارت أحمر لـ$ar',
      'Red card for ${sent?.nameEn ?? pickScorerEn(squad, ar)}',
      playerId: sent?.id,
    ));
  }

  events.add(const MatchEvent(45, 'halftime', null, 'نهاية الشوط الأول', 'Half time'));
  events.add(const MatchEvent(90, 'fulltime', null, 'نهاية المباراة', 'Full time'));
  events.sort((a, b) => a.minute.compareTo(b.minute));

  final motmSquad = hg >= ag ? homeSquad : awaySquad;
  final motmAr = motmSquad.isEmpty ? '' : motmSquad.first.nameAr;
  final motmEn = motmSquad.isEmpty ? '' : motmSquad.first.nameEn;

  return MatchResult(
    homeId: home.clubId,
    awayId: away.clubId,
    homeGoals: hg,
    awayGoals: ag,
    homePossession: hPoss,
    homeShots: hShots,
    awayShots: aShots,
    homeOnTarget: hOnTarget,
    awayOnTarget: aOnTarget,
    events: events,
    motmAr: motmAr,
    motmEn: motmEn,
  );
}

class LeagueRow {
  final int clubId;
  int played = 0;
  int won = 0;
  int drawn = 0;
  int lost = 0;
  int gf = 0;
  int ga = 0;
  LeagueRow(this.clubId);
  int get gd => gf - ga;
  int get points => won * 3 + drawn;
}

/// Sort: points, then goal difference, then goals scored, then head to head.
List<LeagueRow> buildTable(List<int> clubIds, List<MatchResult> results) {
  final rows = {for (final id in clubIds) id: LeagueRow(id)};
  final h2h = <String, int>{};

  for (final m in results) {
    final h = rows[m.homeId];
    final a = rows[m.awayId];
    if (h == null || a == null) continue;
    h.played++;
    a.played++;
    h.gf += m.homeGoals;
    h.ga += m.awayGoals;
    a.gf += m.awayGoals;
    a.ga += m.homeGoals;
    if (m.homeGoals > m.awayGoals) {
      h.won++;
      a.lost++;
    } else if (m.homeGoals < m.awayGoals) {
      a.won++;
      h.lost++;
    } else {
      h.drawn++;
      a.drawn++;
    }
    final key = '${m.homeId}_${m.awayId}';
    h2h[key] = (m.homeGoals - m.awayGoals);
  }

  int h2hScore(int a, int b) {
    final x = h2h['${a}_$b'] ?? 0;
    final y = h2h['${b}_$a'] ?? 0;
    return x - y;
  }

  final list = rows.values.toList();
  list.sort((x, y) {
    final p = y.points.compareTo(x.points);
    if (p != 0) return p;
    final d = y.gd.compareTo(x.gd);
    if (d != 0) return d;
    final g = y.gf.compareTo(x.gf);
    if (g != 0) return g;
    final hh = h2hScore(y.clubId, x.clubId);
    if (hh != 0) return hh;
    return x.clubId.compareTo(y.clubId);
  });
  return list;
}
