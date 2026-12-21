/// One round's money for one club, worked out where the round is worked out.
///
/// The phone used to add up sponsorship, gate money, wages and savings
/// interest by itself. Two phones could then disagree about the same club, so
/// the sum lives here and the server writes the result. The app reads the
/// written figure and shows it; it never computes it.
library;

import 'economy.dart';

/// What the sum needs to know about a club at the moment its round is played.
class EconomyDayInput {
  const EconomyDayInput({
    required this.position,
    required this.stadiumCapacity,
    required this.capacityBuildDays,
    required this.squadValue,
    required this.savings,
    required this.playedAtHome,
  });

  /// League place, 1 for the leaders. Zero or less means no table yet.
  final int position;
  final int stadiumCapacity;

  /// Days left on the stands being built. Work in progress sells no seats.
  final int capacityBuildDays;

  /// The squad's market value, which wages are a share of.
  final int squadValue;
  final int savings;
  final bool playedAtHome;

  Map<String, dynamic> toJson() => {
    'position': position,
    'stadium_capacity': stadiumCapacity,
    'capacity_build_days': capacityBuildDays,
    'squad_value': squadValue,
    'savings': savings,
    'played_at_home': playedAtHome,
  };

  factory EconomyDayInput.fromJson(Map<String, dynamic> j) => EconomyDayInput(
    position: (j['position'] as num).toInt(),
    stadiumCapacity: (j['stadium_capacity'] as num).toInt(),
    capacityBuildDays: (j['capacity_build_days'] as num?)?.toInt() ?? 0,
    squadValue: (j['squad_value'] as num).toInt(),
    savings: (j['savings'] as num?)?.toInt() ?? 0,
    playedAtHome: j['played_at_home'] == true,
  );
}

/// The money one round brings a club, and what it costs.
class EconomyDay {
  const EconomyDay({
    required this.sponsor,
    required this.gate,
    required this.wages,
    required this.interest,
  });

  final int sponsor;
  final int gate;
  final int wages;
  final int interest;

  /// What the round leaves in the account, before anything the manager spends.
  int get net => sponsor + gate + interest - wages;

  Map<String, dynamic> toJson() => {
    'sponsor': sponsor,
    'gate': gate,
    'wages': wages,
    'interest': interest,
    'net': net,
  };
}

/// Sponsorship for a league place: the leaders earn the most.
int sponsorForPosition(int position) {
  final p = position <= 0 ? 20 : position;
  final factor =
      (Economy.sponsorFactorMax - (p - 1) * Economy.sponsorPositionStep).clamp(
        Economy.sponsorFactorMin,
        Economy.sponsorFactorMax,
      );
  return (Economy.sponsorBasePerRound * factor).round();
}

/// Seats sold at a home match, before the ticket price.
int seatsForPosition(int capacity, int position) {
  final posFactor = position <= 0
      ? Economy.attendanceNoRank
      : (1.0 - (position - 1) * Economy.attendancePositionStep).clamp(
          Economy.attendanceFactorMin,
          1.0,
        );
  return (capacity *
          (Economy.attendanceBase * posFactor + Economy.attendanceFloor))
      .round();
}

/// The whole round's economy for one club.
EconomyDay economyForRound(EconomyDayInput i) {
  final gate = (!i.playedAtHome || i.capacityBuildDays > 0)
      ? 0
      : seatsForPosition(i.stadiumCapacity, i.position) * Economy.ticketPrice;
  return EconomyDay(
    sponsor: sponsorForPosition(i.position),
    gate: gate,
    wages: (i.squadValue * Economy.wagesShareOfValue).round(),
    interest: i.savings <= 0 ? 0 : (i.savings * Economy.savingsRate).round(),
  );
}
