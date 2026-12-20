/// Every number the game's economy is built on, in one place.
///
/// The app and the server both read this file, so balancing the game means
/// changing a figure here and nothing else. Nothing else in the code should
/// hold a money figure of its own.
library;

class Economy {
  Economy._();

  // ---- Sponsorship: paid every round, scaled by the league position ----
  static const int sponsorBasePerRound = 2500000;
  static const double sponsorPositionStep = 0.03; // less for every place down
  static const double sponsorFactorMin = 0.9;
  static const double sponsorFactorMax = 1.7;

  // ---- Gate money: seats sold x ticket price ----
  static const int ticketPrice = 60; // Egyptian pounds per seat
  static const double attendanceBase = 0.72;
  static const double attendanceFloor = 0.1;
  static const double attendancePositionStep = 0.02;
  static const double attendanceFactorMin = 0.6;
  static const double attendanceNoRank = 0.7;

  // ---- Wages: a share of the squad's market value, paid every round ----
  static const double wagesShareOfValue = 0.004;

  // ---- Cup: the trophy, and the money for every round a club goes through ----
  static const int cupChampionPrize = 5000000;
  static const List<int> cupAdvanceAwards = [250000, 400000, 700000, 1200000];

  // ---- End of season ----
  static const int leagueTitleBonus = 12000000;
  static const int boardTargetBonus = 5000000;

  // ---- Transfers ----
  static const double agentFee = 0.10; // of the asking price, kept by the agent
  static const double saleProceedsShare = 0.9; // what a sale pays the club
  static const double minAskOfValue = 0.75;
  static const double maxAskOfValue = 2.5;

  // ---- The clubs the manager does not run ----
  static const int aiIncomeBase = 200000;
  static const int aiIncomePerRating = 9000;
  static const int aiIncomePerPitchLevel = 60000;
  static const int aiWagesBase = 120000;
  static const int aiWagesPerRating = 3000;
  static const int aiStartingBudget = 45000000;
  static const int aiStartingBudgetPerRating = 900000;

  // ---- Building work: what each level of the stadium costs ----
  static const List<int> capacityCost = [1500000, 3000000, 5000000];
  static const List<int> pitchCost = [800000, 1600000, 2400000];
  static const List<int> trainingCost = [1200000, 2400000, 3600000];

  // ---- Player upkeep: a share of the player's value, with a floor and a cap ----
  static const double playerUpkeepShare = 0.01;
  static const int playerUpkeepMin = 30000;
  static const int playerUpkeepMax = 250000;

  // ---- Starting money ----
  static const int startingBudget = 45000000;

  // ---- Mission and achievement rewards ----
  static const int missionWin1 = 150000;
  static const int missionWin3 = 400000;
  static const int missionClean3 = 300000;
  static const int missionGoals10 = 350000;
  static const int missionUnbeaten5 = 500000;
  static const int missionTop1 = 1000000;
  static const int missionBuy1 = 250000;
  static const int missionSell1 = 200000;
  static const int missionDev5 = 300000;
  static const int missionCupQf = 400000;
  static const int missionCupSf = 700000;
  static const int missionCupWin = 2000000;
  static const int missionGoals30 = 1500000;
  static const int missionWins10 = 1200000;
  static const int missionUnbeaten10 = 1500000;
  static const int missionSuperWin = 800000;
}
