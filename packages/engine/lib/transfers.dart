import 'economy.dart';

/// A player on the transfer list. The seller is always a real club; there is
/// no instant sale and no house buyer.
class TransferListing {
  final String playerId;
  final int sellerClubId;
  final int askPrice;
  final int listedRound;
  final bool sold;

  const TransferListing({
    required this.playerId,
    required this.sellerClubId,
    required this.askPrice,
    required this.listedRound,
    this.sold = false,
  });
}

enum TransferRejection {
  none,
  alreadySold,
  notOwner,
  selfBuy,
  priceMismatch,
  noFunds,
  buyerSquadFull,
  sellerSquadTooSmall,
}

/// What the server applies in one commit: the buyer pays, the seller is paid
/// what is left after the agent's cut, and the player changes club.
class TransferReceipt {
  final String playerId;
  final int buyerClubId;
  final int sellerClubId;
  final int price;
  final int agentFee;
  final int sellerProceeds;
  final int buyerBudgetAfter;
  final int sellerBudgetAfter;

  const TransferReceipt({
    required this.playerId,
    required this.buyerClubId,
    required this.sellerClubId,
    required this.price,
    required this.agentFee,
    required this.sellerProceeds,
    required this.buyerBudgetAfter,
    required this.sellerBudgetAfter,
  });
}

class TransferOutcome {
  final TransferRejection rejection;
  final TransferReceipt? receipt;
  const TransferOutcome._(this.rejection, this.receipt);
  const TransferOutcome.rejected(TransferRejection r) : this._(r, null);
  const TransferOutcome.done(TransferReceipt r)
    : this._(TransferRejection.none, r);
  bool get accepted => rejection == TransferRejection.none;
}

/// Settles one purchase against the seller's listing and both clubs' money.
///
/// Pure: the same inputs always give the same receipt, so the server can
/// replay it and a test can check it. Exactly-once is the commit's job: the
/// listing may only be marked sold by a create-if-absent write.
TransferOutcome settleTransfer({
  required TransferListing listing,
  required int buyerClubId,
  required int buyerBudget,
  required int sellerBudget,
  required int buyerSquadSize,
  required int sellerSquadSize,
  required bool sellerOwnsPlayer,
  int intentPrice = -1,
  int maxSquad = 50,
  int minSquad = 13,
}) {
  if (listing.sold)
    return const TransferOutcome.rejected(TransferRejection.alreadySold);
  if (buyerClubId == listing.sellerClubId) {
    return const TransferOutcome.rejected(TransferRejection.selfBuy);
  }
  if (!sellerOwnsPlayer) {
    return const TransferOutcome.rejected(TransferRejection.notOwner);
  }
  final price = intentPrice < 0 ? listing.askPrice : intentPrice;
  if (price != listing.askPrice || price <= 0) {
    return const TransferOutcome.rejected(TransferRejection.priceMismatch);
  }
  if (buyerBudget < price) {
    return const TransferOutcome.rejected(TransferRejection.noFunds);
  }
  if (buyerSquadSize >= maxSquad) {
    return const TransferOutcome.rejected(TransferRejection.buyerSquadFull);
  }
  if (sellerSquadSize - 1 < minSquad) {
    return const TransferOutcome.rejected(
      TransferRejection.sellerSquadTooSmall,
    );
  }
  final fee = (price * Economy.agentFee).round();
  return TransferOutcome.done(
    TransferReceipt(
      playerId: listing.playerId,
      buyerClubId: buyerClubId,
      sellerClubId: listing.sellerClubId,
      price: price,
      agentFee: fee,
      sellerProceeds: price - fee,
      buyerBudgetAfter: buyerBudget - price,
      sellerBudgetAfter: sellerBudget + price - fee,
    ),
  );
}
