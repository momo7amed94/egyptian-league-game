import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/transfers.dart';

void main() {
  const listing = TransferListing(
    playerId: 'p1',
    sellerClubId: 3,
    askPrice: 1000000,
    listedRound: 12,
  );

  test('a listed player is bought by a real club, once', () {
    final out = settleTransfer(
      listing: listing,
      buyerClubId: 5,
      buyerBudget: 5000000,
      sellerBudget: 2000000,
      buyerSquadSize: 24,
      sellerSquadSize: 25,
      sellerOwnsPlayer: true,
    );
    expect(out.accepted, isTrue);
    final r = out.receipt!;
    expect(r.buyerBudgetAfter, 4000000);
    expect(r.sellerBudgetAfter, 2900000);
    expect(r.agentFee, 100000);
    expect(
      r.sellerProceeds,
      900000,
      reason: 'the seller keeps the price minus the agent',
    );
    expect(r.playerId, 'p1');
  });

  test('the same listing cannot be sold twice', () {
    const sold = TransferListing(
      playerId: 'p1',
      sellerClubId: 3,
      askPrice: 1000000,
      listedRound: 12,
      sold: true,
    );
    expect(
      settleTransfer(
        listing: sold,
        buyerClubId: 5,
        buyerBudget: 5000000,
        sellerBudget: 0,
        buyerSquadSize: 24,
        sellerSquadSize: 25,
        sellerOwnsPlayer: true,
      ).rejection,
      TransferRejection.alreadySold,
    );
  });

  test('every refusal names why', () {
    TransferRejection why({
      int buyer = 5,
      int budget = 5000000,
      int squad = 24,
      int sellerSquad = 25,
      bool owns = true,
      int price = -1,
    }) => settleTransfer(
      listing: listing,
      buyerClubId: buyer,
      buyerBudget: budget,
      sellerBudget: 0,
      buyerSquadSize: squad,
      sellerSquadSize: sellerSquad,
      sellerOwnsPlayer: owns,
      intentPrice: price,
    ).rejection;
    expect(why(buyer: 3), TransferRejection.selfBuy);
    expect(why(owns: false), TransferRejection.notOwner);
    expect(why(price: 900000), TransferRejection.priceMismatch);
    expect(why(budget: 999999), TransferRejection.noFunds);
    expect(why(squad: 50), TransferRejection.buyerSquadFull);
    expect(why(sellerSquad: 13), TransferRejection.sellerSquadTooSmall);
  });
}
