/// What one round does to a player: how much fuel he has left and how he feels
/// about the game. Kept here so the server works it out and the phone only
/// shows the result.
library;

/// How the club did in the round the player just played.
enum MatchOutcome { won, drew, lost, none }

class PlayerDayInput {
  const PlayerDayInput({
    required this.fitness,
    required this.morale,
    required this.injuryDays,
    required this.banDays,
    required this.played,
    required this.outcome,
  });

  final int fitness;
  final int morale;
  final int injuryDays;
  final int banDays;
  final bool played;
  final MatchOutcome outcome;
}

class PlayerDay {
  const PlayerDay({
    required this.fitness,
    required this.morale,
    required this.injuryDays,
    required this.banDays,
  });

  final int fitness;
  final int morale;
  final int injuryDays;
  final int banDays;

  Map<String, Object> toJson() => {
    'fitness': fitness,
    'morale': morale,
    'injury_days': injuryDays,
    'ban_days': banDays,
  };

  factory PlayerDay.fromJson(Map<String, dynamic> j) => PlayerDay(
    fitness: (j['fitness'] as num).toInt(),
    morale: (j['morale'] as num).toInt(),
    injuryDays: (j['injury_days'] as num?)?.toInt() ?? 0,
    banDays: (j['ban_days'] as num?)?.toInt() ?? 0,
  );
}

/// A starter spends about a third of a tank and the men on the bench refill.
const int fitnessRecovery = 4;
const int fitnessStarterCost = 8;
const int fitnessBenchRecovery = 16;
const int fitnessFloor = 55;
const int fitnessCap = 100;

/// Morale follows the result for the men who played, and sags a little for the
/// ones who watched.
const int moraleWin = 6;
const int moraleDraw = 1;
const int moraleLoss = -6;
const int moraleBench = -1;
const int moraleFloor = 20;
const int moraleCap = 100;

PlayerDay nextPlayerDay(PlayerDayInput i) {
  final fitness =
      (i.fitness + fitnessRecovery + (i.played ? -fitnessStarterCost : fitnessBenchRecovery))
          .clamp(fitnessFloor, fitnessCap);
  var morale = i.morale;
  if (i.played) {
    morale += switch (i.outcome) {
      MatchOutcome.won => moraleWin,
      MatchOutcome.drew => moraleDraw,
      MatchOutcome.lost => moraleLoss,
      MatchOutcome.none => 0,
    };
  } else {
    morale += moraleBench;
  }
  return PlayerDay(
    fitness: fitness,
    morale: morale.clamp(moraleFloor, moraleCap),
    injuryDays: i.injuryDays > 0 ? i.injuryDays - 1 : 0,
    banDays: i.banDays > 0 ? i.banDays - 1 : 0,
  );
}
