import 'dart:math';

export 'transfers.dart';

/// How much one point of tactic bonus is worth in expected goals.
///
/// محمد's own calibration: a 15-point rating gap wins about 75% of matches,
/// 7-8 points about 65%, 3 points about 55%, and a good tactic decides the
/// close ones without overturning a big gap. The rating exponent stays at 32,
/// where the simulation already lands on those numbers, so a full bonus of 8
/// is worth exactly 3 rating points:
///   32 * ln(1 + 8k) = 3  ->  k = 0.0123
// قرار ٢٤ ديسمبر: القوة هي اللي بتحدد الاحتمالات والتكتيك بيميل الماتشات
// المتقاربة، فأثر النقطة الواحدة صغير.
const double tacticBonusPerPoint = 0.008;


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

  /// Each line on its own: the back line, the middle and the front line.
  /// They default to the whole eleven's rating so an older caller keeps the
  /// single-number behaviour.
  final double defRating;
  final double midRating;
  final double attRating;
  final String tactic; // defensive | balanced | attacking
  final String press; // low | mid | high
  final double styleBonus; // formation/style fit, roughly -2..+2
  final int tackling; // 0 careful .. 3 reckless
  final bool human;

  /// How many men stand in each line, and the plan in hand. Both default to
  /// the plain 4-4-2 with a passing game, so an older caller keeps working.
  final int defCount;
  final int midCount;
  final int attCount;
  final String plan;

  /// What the sliders do to each end of the pitch: a slider pushed one way
  /// gives to the attack and takes from the defence. Zero is neutral.
  final double attackBonus;
  final double defenceBonus;

  /// Tactics with a price: an offside trap and man-to-man marking.
  final bool offsideTrap;
  final bool manMarking;

  /// Points taken off both the attack and the defence because players are
  /// standing outside their own position. Summed over the eleven.
  final double positionPenalty;

  const TeamSetup({
    required this.clubId,
    required this.nameAr,
    required this.nameEn,
    required this.squadRating,
    required this.xiRating,
    double? defRating,
    double? midRating,
    double? attRating,
    this.tactic = 'balanced',
    this.press = 'mid',
    this.styleBonus = 0,
    this.tackling = 1,
    this.human = false,
    this.positionPenalty = 0,
    this.defCount = 4,
    this.midCount = 4,
    this.attCount = 2,
    this.plan = 'passing',
    this.attackBonus = 0,
    this.defenceBonus = 0,
    this.offsideTrap = false,
    this.manMarking = false,
  }) : defRating = defRating ?? xiRating,
       midRating = midRating ?? xiRating,
       attRating = attRating ?? xiRating;

  double get attack {
    // The front line does the most, the middle feeds it, the back line still
    // counts: a team is not one average any more.
    var a = attRating * 0.50 + midRating * 0.35 + defRating * 0.15;
    if (tactic == 'attacking') a += 5.0;
    if (tactic == 'defensive') a -= 4.5;
    if (press == 'high') a += 3.0;
    if (press == 'low') a -= 1.0;
    a += styleBonus.clamp(-8.0, 8.0);
    a += attackBonus;
    a -= positionPenalty;
    return a;
  }

  double get defence {
    var d = defRating * 0.50 + midRating * 0.35 + attRating * 0.15;
    if (tactic == 'defensive') d += 5.0;
    if (tactic == 'attacking') d -= 4.5;
    if (press == 'high') d -= 2.5;
    if (press == 'low') d += 2.5;
    d += styleBonus.clamp(-8.0, 8.0);
    d += defenceBonus;
    d -= positionPenalty;
    return d;
  }
}

/// The plan that has the better of another one. Small on purpose: it leans a
/// match, it does not decide it.
const Map<String, String> _planBeats = {
  'wings': 'passing',
  'passing': 'longball',
  'longball': 'counter',
  'counter': 'wings',
  'shoot': 'wings',
};

/// How many rating points a team's shape and plan are worth against this
/// opponent: ±2 for the shape, ±1.5 for the plan.
double shapeEdge(TeamSetup me, TeamSetup them) {
  // Counted from both sides at once, so two teams in the same shape are worth
  // nothing to each other and the total never drifts.
  final front =
      (me.attCount - them.defCount) - (them.attCount - me.defCount);
  final middle = me.midCount - them.midCount;
  return (front * 0.5 + middle * 0.25).clamp(-1.0, 1.0);
}

double planEdge(TeamSetup me, TeamSetup them) {
  if (_planBeats[me.plan] == them.plan) return 2.0;
  if (_planBeats[them.plan] == me.plan) return -2.0;
  return 0.0;
}

/// The referee a round gets: the same man on every device, worked out from
/// the round number alone (1 lenient .. 3 strict).
int refereeForRound(int round) => 1 + (round * 7) % 3;

class MatchEvent {
  final int minute;
  final String type; // kickoff | goal | card | chance | halftime | fulltime
  final int? clubId;
  final String textAr;
  final String textEn;
  final String? playerId; // who it happened to, when the engine knows
  const MatchEvent(
    this.minute,
    this.type,
    this.clubId,
    this.textAr,
    this.textEn, {
    this.playerId,
  });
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
  final int homeCorners;
  final int awayCorners;

  /// Play in each third of the pitch, defensive first, summing to 100.
  final List<int> homeZones;
  final List<int> awayZones;

  /// A rating out of ten for every player who started, by player id.
  final Map<String, double> ratings;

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
    this.homeCorners = 0,
    this.awayCorners = 0,
    this.homeZones = const [33, 34, 33],
    this.awayZones = const [33, 34, 33],
    this.ratings = const {},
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
  final rounds = first.isEmpty
      ? 0
      : first.map((f) => f.round).reduce((a, b) => a > b ? a : b);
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

/// The man the coach sends on from the bench. Not a like-for-like swap by
/// position: the best body for the state of the match. [goalDiff] is from the
/// injured side's point of view.
PlayerPick? pickBenchReplacement(List<PlayerPick> bench, int goalDiff) {
  if (bench.isEmpty) return null;
  double weight(PlayerPick p) {
    var w = p.rating.toDouble();
    if (goalDiff < 0) {
      if (p.group == 'FWD') {
        w += 3;
      } else if (p.group == 'MID') {
        w += 1;
      }
    } else if (goalDiff > 0) {
      if (p.group == 'DEF') {
        w += 3;
      } else if (p.group == 'MID') {
        w += 1;
      }
    } else {
      w += p.group == 'MID' ? 2 : 1;
    }
    return w;
  }

  var bestIdx = 0;
  var bestScore = weight(bench.first);
  for (var i = 1; i < bench.length; i++) {
    final sc = weight(bench[i]);
    if (sc > bestScore) {
      bestScore = sc;
      bestIdx = i;
    }
  }
  return bench.removeAt(bestIdx);
}

MatchResult simulateMatch({
  required TeamSetup home,
  required TeamSetup away,
  required int round,
  required List<PlayerPick> homeSquad,
  required List<PlayerPick> awaySquad,
  List<PlayerPick> homeBench = const [],
  List<PlayerPick> awayBench = const [],
  int refereeStrictness = 2, // 0 lenient .. 4 strict
  double homePitchBoost = 0, // 0 .. 0.06 from the stadium pitch level
  bool neutral = false,
}) {
  final seed = matchSeed(round, home.clubId, away.clubId);
  final r = Random(seed);

  final homeEdge = neutral ? 0.0 : 3.0;
  // "off day": one side in ten turns up 1.5 points worse than its rating
  final hOff = r.nextDouble() < 0.10 ? 1.5 : 0.0;
  final aOff = r.nextDouble() < 0.10 ? 1.5 : 0.0;
  final hAtt =
      (home.attack - hOff) * (1 + (neutral ? 0 : homePitchBoost)) +
      homeEdge +
      shapeEdge(home, away) +
      planEdge(home, away);
  final aAtt = away.attack -
      aOff +
      shapeEdge(away, home) +
      planEdge(away, home);

  // Strength is the boss. Expected goals grow exponentially with the rating
  // gap, so a much stronger side really does dominate (OSM-like), while the
  // weaker side always keeps a small chance. One rating point is worth
  // about 0.083 of a goal around the middle of the range.
  var hLambda = (neutral ? 1.22 : 1.45) * exp((hAtt - away.defence) / 32.0);
  var aLambda = 1.22 * exp((aAtt - home.defence) / 32.0);
  // a well-built tactic is worth a good chunk on top of the rating points
  hLambda *= (1 + home.styleBonus.clamp(-8.0, 8.0) * tacticBonusPerPoint);
  aLambda *= (1 + away.styleBonus.clamp(-8.0, 8.0) * tacticBonusPerPoint);
  // Tactics with a price (قرار ٢٤ ديسمبر): the offside trap holds a side that
  // builds slowly, and hands a real chance to a side that goes direct. Man
  // marking squeezes the man but costs cards.
  bool direct(String plan) =>
      plan == 'longball' || plan == 'counter' || plan == 'wings';
  if (home.offsideTrap) {
    hLambda *= direct(away.plan) ? 1.10 : 0.94;
    aLambda *= direct(away.plan) ? 1.10 : 0.96;
  }
  if (away.offsideTrap) {
    aLambda *= direct(home.plan) ? 1.10 : 0.94;
    hLambda *= direct(home.plan) ? 1.10 : 0.96;
  }
  if (home.manMarking) aLambda *= 0.96;
  if (away.manMarking) hLambda *= 0.96;

  hLambda = hLambda.clamp(0.06, 5.5).toDouble();
  aLambda = aLambda.clamp(0.06, 5.5).toDouble();

  // Cards are decided first: a sending off changes the rest of the match.
  // A strict referee does not add a card to the match; he books the same
  // challenges the lenient one lets go, so strictness multiplies the
  // flashpoints instead of sitting beside them. Otherwise the strict referee
  // caps tackling at a gentler level and ends up with the fewest cards, which
  // is backwards.
  final strictness = refereeStrictness.clamp(0, 4);
  final tackleCards = (home.tackling + away.tackling) ~/ 2; // 0..3
  final flashpoints =
      1 +
      r.nextInt(2) +
      (home.press == 'high' ? 1 : 0) +
      (away.press == 'high' ? 1 : 0) +
      (home.manMarking ? 1 : 0) +
      (away.manMarking ? 1 : 0) +
      tackleCards;
  var cards = (flashpoints * (1.0 + 0.18 * strictness)).round();
  cards = cards.clamp(0, 9);
  // A sending off is possible at every referee, and likelier the stricter he
  // is and the harder the two sides go into the tackle.
  final reckless = (home.tackling == 3 ? 1 : 0) + (away.tackling == 3 ? 1 : 0);
  final redChance = (0.015 + 0.02 * strictness + 0.03 * reckless).clamp(
    0.0,
    0.6,
  );
  final sendOff = r.nextDouble() < redChance ? 1 : 0;
  var homeReds = 0;
  var awayReds = 0;
  for (var i = 0; i < sendOff; i++) {
    final homeRed = r.nextBool();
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
    // the coach covers the hole with a tactical change: a defensive plan and a
    // low press for the rest of the match, not a reshuffle of the line
    hLambda *= 0.94;
    aLambda *= 0.97;
  }
  if (awayReds > 0) {
    aLambda *= pow(0.86, awayReds);
    hLambda *= pow(1.14, awayReds);
    aLambda *= 0.94;
    hLambda *= 0.97;
  }
  // Automatic substitutions. Nobody touches anything: a man goes down and the
  // bench covers him. The man who comes on is not picked by position — the
  // coach takes the best body for the state of the match (a forward when the
  // side is behind, a defender when it is ahead, the middle when it is level).
  // With an empty bench the side is left a man short, and that shortfall
  // really does cost it on both ends.
  final subs = <MatchEvent>[];
  final pendingInjuries =
      <({bool home, PlayerPick hurt, int minute, List<PlayerPick> bench})>[];

  for (var side = 0; side < 2; side++) {
    final homeSide = side == 0;
    final squad = homeSide ? homeSquad : awaySquad;
    final bench = List<PlayerPick>.of(homeSide ? homeBench : awayBench);
    if (squad.isEmpty) continue;
    if (r.nextDouble() >= 0.12) continue; // roughly one match in eight
    final hurt = squad[r.nextInt(squad.length)];
    final minute = 15 + r.nextInt(70);
    if (bench.isNotEmpty) {
      pendingInjuries.add((
        home: homeSide,
        hurt: hurt,
        minute: minute,
        bench: bench,
      ));
      continue;
    }
    subs.add(
      MatchEvent(
        minute,
        'injury',
        homeSide ? home.clubId : away.clubId,
        'إصابة لـ${hurt.nameAr}',
        'Injury to ${hurt.nameEn}',
        playerId: hurt.id,
      ),
    );
    // no cover on the bench: a man short
    if (homeSide) {
      hLambda *= 0.90;
      aLambda *= 1.10;
    } else {
      aLambda *= 0.90;
      hLambda *= 1.10;
    }
  }

  hLambda = hLambda.clamp(0.06, 5.5).toDouble();
  aLambda = aLambda.clamp(0.06, 5.5).toDouble();

  var hg = _poisson(r, hLambda);
  var ag = _poisson(r, aLambda);

  // possession is won in the middle of the pitch, not by the eleven's average
  final gap = (home.midRating - away.midRating);
  var hPoss =
      (50 +
              gap * 0.9 +
              (home.tactic == 'attacking' ? 3 : 0) -
              (away.tactic == 'defensive' ? 2 : 0))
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
  final goalLog = <({int minute, bool home})>[];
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
    goalLog.add((minute: m, home: homeGoal));
    events.add(
      MatchEvent(
        m,
        'goal',
        homeGoal ? home.clubId : away.clubId,
        'هدف! $ar',
        'Goal! $en',
        playerId: scorer?.id,
      ),
    );
  }

  // Now that the score is known, the bench cover is picked for the state of
  // the match at the minute the man went down.
  for (final p in pendingInjuries) {
    var diff = 0;
    for (final g in goalLog) {
      if (g.minute > p.minute) continue;
      diff += g.home ? 1 : -1;
    }
    if (!p.home) diff = -diff;
    final replacement = pickBenchReplacement(p.bench, diff);
    subs.add(
      MatchEvent(
        p.minute,
        'injury',
        p.home ? home.clubId : away.clubId,
        'إصابة لـ${p.hurt.nameAr}',
        'Injury to ${p.hurt.nameEn}',
        playerId: p.hurt.id,
      ),
    );
    if (replacement != null) {
      subs.add(
        MatchEvent(
          p.minute,
          'sub',
          p.home ? home.clubId : away.clubId,
          'تبديل تلقائي: ${replacement.nameAr} نزل مكان ${p.hurt.nameAr}',
          'Automatic substitution: ${replacement.nameEn} on for ${p.hurt.nameEn}',
          playerId: replacement.id,
        ),
      );
    }
  }

  for (var i = 0; i < cards; i++) {
    final homeCard = r.nextBool();
    final squad = homeCard ? homeSquad : awaySquad;
    final booked = pickScorerPick(squad, r);
    final ar = booked?.nameAr ?? pickScorer(squad);
    events.add(
      MatchEvent(
        1 + r.nextInt(90),
        'card',
        homeCard ? home.clubId : away.clubId,
        'كارت أصفر لـ$ar',
        'Yellow card for ${booked?.nameEn ?? pickScorerEn(squad, ar)}',
        playerId: booked?.id,
      ),
    );
  }

  for (var i = 0; i < sendOff; i++) {
    final homeRed = i.isEven ? home.tackling == 3 : away.tackling == 3;
    final squad = homeRed ? homeSquad : awaySquad;
    final sent = pickScorerPick(squad, r);
    final ar = sent?.nameAr ?? pickScorer(squad);
    final minute = 20 + r.nextInt(70);
    events.add(
      MatchEvent(
        minute,
        'red',
        homeRed ? home.clubId : away.clubId,
        'كارت أحمر لـ$ar',
        'Red card for ${sent?.nameEn ?? pickScorerEn(squad, ar)}',
        playerId: sent?.id,
      ),
    );
    {
      // the coach reacts to the sending off with a tactical change that covers
      // the hole: a defensive plan and a low press for the rest of the match
      events.add(
        MatchEvent(
          minute,
          'tactic',
          homeRed ? home.clubId : away.clubId,
          'تغيير تكتيكي بعد الطرد: ${homeRed ? home.nameAr : away.nameAr} رجع لخطة دفاعية بضغط منخفض لسد الفراغ',
          'Tactical change after the red: ${homeRed ? home.nameEn : away.nameEn} drops into a defensive plan to cover the hole',
        ),
      );
    }
  }

  // The timeline shows the match itself, not only the score: attacks and
  // tackles come from the same seed, so the same fixture always plays the same.
  final attackCount = ((hShots + aShots) / 2.5).round().clamp(6, 26);
  for (var i = 0; i < attackCount; i++) {
    final homeAttack = r.nextDouble() < hPoss / 100;
    final side = homeAttack ? home : away;
    final squad = homeAttack ? homeSquad : awaySquad;
    final man = pickScorerPick(squad, r);
    events.add(
      MatchEvent(
        1 + r.nextInt(89),
        'attack',
        side.clubId,
        man == null
            ? 'هجمة لـ${side.nameAr}'
            : 'هجمة لـ${side.nameAr} بقيادة ${man.nameAr}',
        man == null
            ? 'Attack for ${side.nameEn}'
            : 'Attack for ${side.nameEn} through ${man.nameEn}',
        playerId: man?.id,
      ),
    );
  }
  final tackleCount = (cards + 3).clamp(3, 9);
  for (var i = 0; i < tackleCount; i++) {
    final homeTackle = r.nextBool();
    final side = homeTackle ? home : away;
    final squad = homeTackle ? homeSquad : awaySquad;
    final man = pickScorerPick(squad, r);
    events.add(
      MatchEvent(
        1 + r.nextInt(89),
        'tackle',
        side.clubId,
        man == null ? 'تدخل من ${side.nameAr}' : 'تدخل من ${man.nameAr}',
        man == null ? 'Tackle by ${side.nameEn}' : 'Tackle by ${man.nameEn}',
        playerId: man?.id,
      ),
    );
  }

  events.addAll(subs);
  events.add(
    const MatchEvent(45, 'halftime', null, 'نهاية الشوط الأول', 'Half time'),
  );
  events.add(
    const MatchEvent(90, 'fulltime', null, 'نهاية المباراة', 'Full time'),
  );
  int order(String type) => switch (type) {
    'kickoff' => 0,
    'fulltime' => 3,
    _ => 1,
  };
  events.sort((a, b) {
    final byMinute = a.minute.compareTo(b.minute);
    if (byMinute != 0) return byMinute;
    return order(a.type).compareTo(order(b.type));
  });

  // Corners follow the shots a side had: more pressure, more corners.
  final hCorners = (hShots * 0.34 + r.nextInt(3)).round();
  final aCorners = (aShots * 0.34 + r.nextInt(3)).round();

  // Where the play happened. The side with the ball and an attacking plan
  // spends more of the match in the other side's third.
  List<int> zonesOf(int poss, String tactic) {
    var att =
        16 +
        (poss * 0.20).round() +
        (tactic == 'attacking' ? 7 : (tactic == 'defensive' ? -4 : 0));
    var def =
        16 + ((100 - poss) * 0.20).round() + (tactic == 'defensive' ? 6 : 0);
    att = att.clamp(10, 45);
    def = def.clamp(10, 45);
    return [def, 100 - att - def, att];
  }

  // A rating out of ten for every starter, from what actually happened in the
  // match: goals, cards, the clean sheet, the result, and a small variation so
  // two defenders in the same back four do not read identically.
  final goalsBy = <String, int>{};
  final cardsBy = <String, int>{};
  for (final e in events) {
    final id = e.playerId;
    if (id == null) continue;
    if (e.type == 'goal') {
      goalsBy[id] = (goalsBy[id] ?? 0) + 1;
    } else if (e.type == 'card' || e.type == 'red') {
      cardsBy[id] = (cardsBy[id] ?? 0) + 1;
    }
  }
  final ratings = <String, double>{};
  void rate(List<PlayerPick> squad, int scored, int conceded) {
    for (final p in squad) {
      var v = 6.2 + (goalsBy[p.id] ?? 0) * 1.1 - (cardsBy[p.id] ?? 0) * 0.35;
      if (p.group == 'GK' || p.group == 'DEF') {
        v += conceded == 0 ? 0.5 : -conceded * 0.12;
      }
      if (p.group == 'FWD' && (goalsBy[p.id] ?? 0) == 0) v -= 0.15;
      v += scored > conceded ? 0.35 : (scored < conceded ? -0.25 : 0.05);
      v += (r.nextDouble() - 0.5) * 0.6;
      ratings[p.id] = double.parse(v.clamp(4.0, 10.0).toStringAsFixed(1));
    }
  }

  rate(homeSquad, hg, ag);
  rate(awaySquad, ag, hg);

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
    homeCorners: hCorners,
    awayCorners: aCorners,
    homeZones: zonesOf(hPoss, home.tactic),
    awayZones: zonesOf(100 - hPoss, away.tactic),
    ratings: ratings,
  );
}

/// What the analyst says after the whistle. One line, drawn from the numbers
/// the match actually produced, so it never contradicts the report beside it.
String punditLine({
  required bool arabic,
  required int possession,
  required int goalsFor,
  required int goalsAgainst,
  required int shots,
  required int onTarget,
}) {
  final clinical = shots > 0 && onTarget / shots >= 0.5;
  if (goalsFor > goalsAgainst) {
    if (possession < 45) {
      return arabic
          ? 'كسبت من غير الكورة — دفاع منظم وهجمة قليلة وحاسمة.'
          : 'You won without the ball: organised at the back, few chances, all of them taken.';
    }
    return clinical
        ? (arabic
              ? 'كسبت لأنك دقيق: نص تسديداتك على المرمى.'
              : 'You won on accuracy: half your shots found the target.')
        : (arabic
              ? 'كسبت بالكرة والأرضية — استحواذ أكتر وفرص أكتر.'
              : 'You won with the ball and the pitch: more possession, more chances.');
  }
  if (goalsFor == goalsAgainst) {
    return possession >= 55
        ? (arabic
              ? 'سيطرت وماسجلتش — الاستحواذ من غير هدف مالوش قيمة.'
              : 'You dominated and did not score: possession without a goal buys nothing.')
        : (arabic
              ? 'تعادل في ماتش متكافئ — نقطة من غير خسارة.'
              : 'A draw in an even match: a point without a defeat.');
  }
  if (possession >= 55) {
    return arabic
        ? 'استحوذت وخسرت — الفريق محتاج حد يجيب الجون.'
        : 'You had the ball and lost: the side needs someone to finish.';
  }
  return arabic
      ? 'خسرت وأنت مش ماسك الكورة — الخصم فرض إيقاعه.'
      : 'You lost without the ball: the opponent set the tempo.';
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
///
/// With [carryOutside] a match counts for whichever of its two clubs is in the
/// table even when the other one is not: that is how the Egyptian Premier
/// League group tables work, where the points from the single round carry into
/// the championship or relegation group including the results against clubs
/// that stayed in the other group.
List<LeagueRow> buildTable(
  List<int> clubIds,
  List<MatchResult> results, {
  bool carryOutside = false,
}) {
  final rows = {for (final id in clubIds) id: LeagueRow(id)};
  final h2h = <String, int>{};

  for (final m in results) {
    final h = rows[m.homeId];
    final a = rows[m.awayId];
    if (h == null && a == null) continue;
    if (!carryOutside && (h == null || a == null)) continue;
    if (h != null) {
      h.played++;
      h.gf += m.homeGoals;
      h.ga += m.awayGoals;
      if (m.homeGoals > m.awayGoals) {
        h.won++;
      } else if (m.homeGoals < m.awayGoals) {
        h.lost++;
      } else {
        h.drawn++;
      }
    }
    if (a != null) {
      a.played++;
      a.gf += m.awayGoals;
      a.ga += m.homeGoals;
      if (m.awayGoals > m.homeGoals) {
        a.won++;
      } else if (m.awayGoals < m.homeGoals) {
        a.lost++;
      } else {
        a.drawn++;
      }
    }
    if (h != null && a != null) {
      final key = '${m.homeId}_${m.awayId}';
      h2h[key] = (m.homeGoals - m.awayGoals);
    }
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

// ---------------------------------------------------------------------------
// Knockout: extra time and penalty shootouts
//
// A cup tie that is level after 90 minutes goes to 30 minutes of extra time
// (2 x 15) played by the same engine, with both sides carrying their fatigue
// as a rating penalty. A tie that is still level goes to a shootout decided by
// the takers' ratings, the opposing keeper and the squad's morale.
// ---------------------------------------------------------------------------

class ExtraTimeResult {
  final int homeGoals; // goals scored in the 30 minutes only
  final int awayGoals;
  final List<MatchEvent> events; // minutes 91..120
  const ExtraTimeResult(this.homeGoals, this.awayGoals, this.events);
}

ExtraTimeResult playExtraTime({
  required TeamSetup home,
  required TeamSetup away,
  required int round,
  required double homeFatigue, // 0 = fresh, 1 = empty tank
  required double awayFatigue,
  bool neutral = false,
}) {
  final r = Random(matchSeed(round, home.clubId, away.clubId) ^ 0x5f3a91);
  final hFat = homeFatigue.clamp(0.0, 1.0);
  final aFat = awayFatigue.clamp(0.0, 1.0);

  // tired legs: the attack loses up to 4 points and the defence up to 7, so a
  // spent side both scores less and concedes more; the home edge halves
  final hAtt = home.attack - 4.0 * hFat + (neutral ? 0.0 : 1.5);
  final aAtt = away.attack - 4.0 * aFat;
  final hDef = home.defence - 7.0 * hFat;
  final aDef = away.defence - 7.0 * aFat;

  // 30 minutes out of 90
  var hLambda =
      ((neutral ? 1.22 : 1.45) * 30.0 / 90.0) * exp((hAtt - aDef) / 32.0);
  var aLambda = (1.22 * 30.0 / 90.0) * exp((aAtt - hDef) / 32.0);
  hLambda = hLambda.clamp(0.02, neutral ? 2.0 : 2.2).toDouble();
  aLambda = aLambda.clamp(0.02, 2.0).toDouble();

  final hg = _poisson(r, hLambda);
  final ag = _poisson(r, aLambda);

  final events = <MatchEvent>[];
  void addGoals(
    int count,
    int clubId,
    String nameAr,
    String nameEn,
    int from,
    int to,
  ) {
    for (var i = 0; i < count; i++) {
      final minute = from + r.nextInt(to - from + 1);
      events.add(
        MatchEvent(
          minute,
          'goal',
          clubId,
          'هدف لـ $nameAr',
          'Goal for $nameEn',
        ),
      );
    }
  }

  addGoals(hg, home.clubId, home.nameAr, home.nameEn, 91, 120);
  addGoals(ag, away.clubId, away.nameAr, away.nameEn, 91, 120);
  events.add(
    const MatchEvent(
      120,
      'fulltime',
      null,
      'نهاية الوقت الإضافي',
      'End of extra time',
    ),
  );
  events.sort((a, b) => a.minute.compareTo(b.minute));
  return ExtraTimeResult(hg, ag, events);
}

class ShootoutResult {
  final int homeScore;
  final int awayScore;
  final List<String> log; // one line per kick, for the timeline
  const ShootoutResult(this.homeScore, this.awayScore, this.log);
}

/// Best-of-five, then sudden death. Each kick is scored with probability
/// driven by the taker's rating against the opposing keeper, plus morale.
ShootoutResult penaltyShootout({
  required List<PlayerPick> homeSquad,
  required List<PlayerPick> awaySquad,
  required double homeMorale, // 0..1
  required double awayMorale,
  required int seed,
}) {
  final r = Random(seed);
  final takers = <List<PlayerPick>>[];
  takers.add(
    homeSquad.isEmpty
        ? const []
        : (List<PlayerPick>.from(homeSquad)
            ..sort((a, b) => b.rating.compareTo(a.rating))),
  );
  takers.add(
    awaySquad.isEmpty
        ? const []
        : (List<PlayerPick>.from(awaySquad)
            ..sort((a, b) => b.rating.compareTo(a.rating))),
  );

  int keeperRating(List<PlayerPick> squad) {
    var best = 0;
    for (final p in squad) {
      if (p.group == 'GK' && p.rating > best) best = p.rating;
    }
    return best == 0 ? 55 : best;
  }

  final keepers = [keeperRating(awaySquad), keeperRating(homeSquad)];
  final scores = [0, 0];
  final taken = [0, 0];
  final log = <String>[];

  double chance(int side) {
    final squad = takers[side];
    if (squad.isEmpty) return 0.7;
    final taker = squad[taken[side] % squad.length].rating;
    final keeper = keepers[side];
    final mor = side == 0 ? homeMorale : awayMorale;
    final p = 0.62 + (taker - keeper) / 110.0 + (mor - 0.7) * 0.15;
    return p.clamp(0.40, 0.93).toDouble();
  }

  // best of five, stopping as soon as the result cannot change
  for (var round = 0; round < 5; round++) {
    for (var side = 0; side < 2; side++) {
      final scored = r.nextDouble() < chance(side);
      taken[side]++;
      if (scored) scores[side]++;
      log.add('${side == 0 ? 'home' : 'away'}:${scored ? 1 : 0}');
    }
    final leftH = 5 - taken[0];
    final leftA = 5 - taken[1];
    if (scores[0] > scores[1] + leftA) break;
    if (scores[1] > scores[0] + leftH) break;
    if (round == 4 && scores[0] != scores[1]) break;
  }

  // sudden death
  var guard = 0;
  while (scores[0] == scores[1] && guard < 20) {
    for (var side = 0; side < 2; side++) {
      final scored = r.nextDouble() < chance(side);
      taken[side]++;
      if (scored) scores[side]++;
      log.add('${side == 0 ? 'home' : 'away'}:${scored ? 1 : 0}');
    }
    guard++;
  }
  if (scores[0] == scores[1]) {
    // practically impossible, but never leave a tie unresolved
    if (r.nextBool()) {
      scores[0]++;
    } else {
      scores[1]++;
    }
  }
  return ShootoutResult(scores[0], scores[1], log);
}
