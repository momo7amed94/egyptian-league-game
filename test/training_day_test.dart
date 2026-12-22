import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/training_day.dart';

void main() {
  test('a starter spends fuel and the bench refills', () {
    final starter = nextPlayerDay(
      const PlayerDayInput(
        fitness: 90,
        morale: 60,
        injuryDays: 0,
        banDays: 0,
        played: true,
        outcome: MatchOutcome.won,
      ),
    );
    expect(starter.fitness, 86);
    expect(starter.morale, 66);

    final bench = nextPlayerDay(
      const PlayerDayInput(
        fitness: 60,
        morale: 60,
        injuryDays: 0,
        banDays: 0,
        played: false,
        outcome: MatchOutcome.won,
      ),
    );
    expect(bench.fitness, 80);
    expect(bench.morale, 59);
  });

  test('fitness never drops below the floor the board set', () {
    final tired = nextPlayerDay(
      const PlayerDayInput(
        fitness: 56,
        morale: 40,
        injuryDays: 0,
        banDays: 0,
        played: true,
        outcome: MatchOutcome.lost,
      ),
    );
    expect(tired.fitness, 55);
    expect(tired.morale, 34);
  });

  test('fitness never passes a hundred', () {
    final rested = nextPlayerDay(
      const PlayerDayInput(
        fitness: 95,
        morale: 90,
        injuryDays: 0,
        banDays: 0,
        played: false,
        outcome: MatchOutcome.none,
      ),
    );
    expect(rested.fitness, 100);
    expect(rested.morale, 89);
  });

  test('a knock and a ban both count down', () {
    final hurt = nextPlayerDay(
      const PlayerDayInput(
        fitness: 70,
        morale: 50,
        injuryDays: 2,
        banDays: 1,
        played: false,
        outcome: MatchOutcome.none,
      ),
    );
    expect(hurt.injuryDays, 1);
    expect(hurt.banDays, 0);
  });

  test('the day survives a round trip through json', () {
    const day = PlayerDay(fitness: 77, morale: 55, injuryDays: 1, banDays: 0);
    expect(PlayerDay.fromJson(day.toJson()).fitness, 77);
    expect(PlayerDay.fromJson(day.toJson()).injuryDays, 1);
  });
}
