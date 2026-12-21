import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/economy.dart';
import 'package:egypt_engine/economy_day.dart';

void main() {
  const input = EconomyDayInput(
    position: 1,
    stadiumCapacity: 20000,
    capacityBuildDays: 0,
    squadValue: 50000000,
    savings: 1000000,
    playedAtHome: true,
  );

  test('the leaders get the top sponsorship factor', () {
    expect(sponsorForPosition(1), (Economy.sponsorBasePerRound * 1.7).round());
    // 17 places down costs 3% each: 1.7 - 0.51 = 1.19.
    expect(sponsorForPosition(18), 476000);
    expect(sponsorForPosition(60), (Economy.sponsorBasePerRound * 0.9).round());
  });

  test('a full house at the top of the table sells most of the seats', () {
    expect(seatsForPosition(20000, 1), 16400);
    expect(seatsForPosition(20000, 1) * Economy.ticketPrice, 410000);
  });

  test('the round adds up', () {
    final day = economyForRound(input);
    expect(day.sponsor, (Economy.sponsorBasePerRound * 1.7).round());
    expect(day.gate, 410000);
    expect(day.wages, 1000000);
    expect(day.interest, 20000);
    expect(day.net, day.sponsor + 410000 + 20000 - 1000000);
  });

  test('an away round pays no gate money', () {
    const away = EconomyDayInput(
      position: 1,
      stadiumCapacity: 20000,
      capacityBuildDays: 0,
      squadValue: 50000000,
      savings: 0,
      playedAtHome: false,
    );
    final day = economyForRound(away);
    expect(day.gate, 0);
    expect(day.interest, 0);
  });

  test('stands under construction sell nothing', () {
    const building = EconomyDayInput(
      position: 4,
      stadiumCapacity: 20000,
      capacityBuildDays: 2,
      squadValue: 0,
      savings: 0,
      playedAtHome: true,
    );
    expect(economyForRound(building).gate, 0);
  });

  test('the sum survives a round trip through json', () {
    final day = economyForRound(input);
    final back = EconomyDayInput.fromJson(input.toJson());
    expect(economyForRound(back).net, day.net);
    expect(day.toJson()['net'], day.net);
  });
}
