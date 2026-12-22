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

// ---------------------------------------------------------------------------
// Offers
//
// OSM keeps two separate roads to a player. A player on the transfer list is
// bought at the listed price, at once. Any other player at another club is
// reached by an offer: that club says yes, no, or a counter, and the two sides
// keep answering until one of them says yes. An open offer carries no clock:
// it waits for the club to answer or for the manager to pull it back.
//
// The club that will pay is always [Offer.fromClubId], whichever side proposed
// the last number, so the money never has to be read backwards.
// ---------------------------------------------------------------------------

/// Where an offer stands. [countered] means a new number replaced it in the
/// same chain; it is closed, not refused.
enum OfferStatus { open, accepted, rejected, withdrawn, countered }

class Offer {
  final String id;
  final String playerId;

  /// The club that pays: the buying side of the chain.
  final int fromClubId;

  /// The club that owns the player: the selling side of the chain.
  final int toClubId;
  final int amount;
  final OfferStatus status;

  /// Which of the two clubs put this number on the table. The other one is
  /// the club that has to answer it.
  final int proposedByClubId;

  /// The offer this one answers, when it is a counter.
  final String? parentId;
  final int round;

  const Offer({
    required this.id,
    required this.playerId,
    required this.fromClubId,
    required this.toClubId,
    required this.amount,
    required this.proposedByClubId,
    this.status = OfferStatus.open,
    this.parentId,
    this.round = 0,
  });

  int get buyerClubId => fromClubId;
  int get sellerClubId => toClubId;

  /// The club that has to answer this number.
  int get answererClubId =>
      proposedByClubId == fromClubId ? toClubId : fromClubId;

  Offer copyWith({int? amount, OfferStatus? status}) => Offer(
    id: id,
    playerId: playerId,
    fromClubId: fromClubId,
    toClubId: toClubId,
    amount: amount ?? this.amount,
    proposedByClubId: proposedByClubId,
    status: status ?? this.status,
    parentId: parentId,
    round: round,
  );

  String encode() => [
    id,
    playerId,
    fromClubId,
    toClubId,
    amount,
    status.name,
    proposedByClubId,
    parentId ?? '',
    round,
  ].join('|');

  static Offer? decode(String raw) {
    final p = raw.split('|');
    if (p.length < 9) return null;
    final from = int.tryParse(p[2]);
    final to = int.tryParse(p[3]);
    final amount = int.tryParse(p[4]);
    final by = int.tryParse(p[6]);
    final round = int.tryParse(p[8]) ?? 0;
    if (from == null || to == null || amount == null || by == null) return null;
    return Offer(
      id: p[0],
      playerId: p[1],
      fromClubId: from,
      toClubId: to,
      amount: amount,
      proposedByClubId: by,
      status: OfferStatus.values.firstWhere(
        (s) => s.name == p[5],
        orElse: () => OfferStatus.open,
      ),
      parentId: p[7].isEmpty ? null : p[7],
      round: round,
    );
  }
}

/// The number the other club puts on the table in answer to [from]. Same two
/// clubs and the same player; only the amount and who proposed it change.
Offer counterOffer({
  required Offer from,
  required int clubId,
  required int amount,
  required String id,
  int round = 0,
}) => Offer(
  id: id,
  playerId: from.playerId,
  fromClubId: from.fromClubId,
  toClubId: from.toClubId,
  amount: amount,
  proposedByClubId: clubId,
  parentId: from.id,
  round: round,
);

/// Money already promised to open offers, so the same money cannot be spent
/// twice. A closed offer stops counting the moment its status changes.
int reservedBy(
  int clubId,
  Iterable<Offer> offers, {
  Set<String> except = const {},
}) {
  var sum = 0;
  for (final o in offers) {
    if (o.status != OfferStatus.open) continue;
    if (o.fromClubId != clubId) continue;
    if (except.contains(o.id)) continue;
    sum += o.amount;
  }
  return sum;
}

/// What is really free to offer: the budget minus what the open offers hold.
int availableToOffer({
  required int clubId,
  required int budget,
  required Iterable<Offer> offers,
  Set<String> except = const {},
}) => budget - reservedBy(clubId, offers, except: except);

enum OfferRejection {
  none,
  badAmount,
  ownPlayer,
  overAvailable,
  squadFull,
  sellerTooSmall,
  playerGone,
  notAddressedToMe,
  notMine,
  alreadyClosed,
}

class OfferCheck {
  final OfferRejection rejection;
  const OfferCheck._(this.rejection);
  const OfferCheck.ok() : rejection = OfferRejection.none;
  const OfferCheck.refused(OfferRejection r) : rejection = r;
  bool get ok => rejection == OfferRejection.none;
}

/// A manager may put a number on another club's player as long as the money
/// is free, it is not his own player, and his squad has room.
OfferCheck canPlaceOffer({
  required int fromClubId,
  required int toClubId,
  required int amount,
  required int budget,
  required Iterable<Offer> offers,
  required int buyerSquadSize,
  int maxSquad = 50,
}) {
  if (amount <= 0) return const OfferCheck.refused(OfferRejection.badAmount);
  if (fromClubId == toClubId) {
    return const OfferCheck.refused(OfferRejection.ownPlayer);
  }
  if (buyerSquadSize >= maxSquad) {
    return const OfferCheck.refused(OfferRejection.squadFull);
  }
  final free = availableToOffer(
    clubId: fromClubId,
    budget: budget,
    offers: offers,
  );
  if (amount > free) {
    return const OfferCheck.refused(OfferRejection.overAvailable);
  }
  return const OfferCheck.ok();
}

/// Whether [clubId] may answer [offer] with yes, no or a new number.
///
/// Only the club that did not propose the current number may answer it, and a
/// buying club may only answer with money it actually has free once its other
/// open offers are counted. That is what keeps two accepted offers from
/// putting a club in the red.
OfferCheck canAnswerOffer({
  required Offer offer,
  required int clubId,
  required int budget,
  required Iterable<Offer> offers,
  required int answererSquadSize,
  required bool sellerOwnsPlayer,
  int maxSquad = 50,
  int minSquad = 13,
}) {
  if (offer.status != OfferStatus.open) {
    return const OfferCheck.refused(OfferRejection.alreadyClosed);
  }
  if (clubId != offer.fromClubId && clubId != offer.toClubId) {
    return const OfferCheck.refused(OfferRejection.notAddressedToMe);
  }
  if (clubId == offer.proposedByClubId) {
    return const OfferCheck.refused(OfferRejection.notAddressedToMe);
  }
  if (!sellerOwnsPlayer) {
    return const OfferCheck.refused(OfferRejection.playerGone);
  }
  if (clubId == offer.fromClubId) {
    // The buying club answering a counter: the money must still be free with
    // this offer's own reservation taken out of the sum.
    final free = availableToOffer(
      clubId: clubId,
      budget: budget,
      offers: offers,
      except: {offer.id},
    );
    if (offer.amount > free) {
      return const OfferCheck.refused(OfferRejection.overAvailable);
    }
    if (answererSquadSize >= maxSquad) {
      return const OfferCheck.refused(OfferRejection.squadFull);
    }
  } else if (answererSquadSize - 1 < minSquad) {
    return const OfferCheck.refused(OfferRejection.sellerTooSmall);
  }
  return const OfferCheck.ok();
}

/// Applies an agreed offer: the buying club pays, the selling club is paid
/// what is left after the agent's cut, and the player changes club.
///
/// Unlike [settleTransfer] there is no listed price to match: the amount on
/// the offer is the price the two clubs agreed on.
TransferOutcome settleOffer({
  required Offer offer,
  required int buyerBudget,
  required int sellerBudget,
  required int buyerSquadSize,
  required int sellerSquadSize,
  required bool sellerOwnsPlayer,
  int maxSquad = 50,
  int minSquad = 13,
}) {
  if (offer.status != OfferStatus.open) {
    return const TransferOutcome.rejected(TransferRejection.alreadySold);
  }
  if (offer.amount <= 0) {
    return const TransferOutcome.rejected(TransferRejection.priceMismatch);
  }
  if (offer.fromClubId == offer.toClubId) {
    return const TransferOutcome.rejected(TransferRejection.selfBuy);
  }
  if (!sellerOwnsPlayer) {
    return const TransferOutcome.rejected(TransferRejection.notOwner);
  }
  if (buyerBudget < offer.amount) {
    return const TransferOutcome.rejected(TransferRejection.noFunds);
  }
  if (buyerSquadSize >= maxSquad) {
    return const TransferOutcome.rejected(TransferRejection.buyerSquadFull);
  }
  if (sellerSquadSize - 1 < minSquad) {
    return const TransferOutcome.rejected(TransferRejection.sellerSquadTooSmall);
  }
  final fee = (offer.amount * Economy.agentFee).round();
  return TransferOutcome.done(
    TransferReceipt(
      playerId: offer.playerId,
      buyerClubId: offer.fromClubId,
      sellerClubId: offer.toClubId,
      price: offer.amount,
      agentFee: fee,
      sellerProceeds: offer.amount - fee,
      buyerBudgetAfter: buyerBudget - offer.amount,
      sellerBudgetAfter: sellerBudget + offer.amount - fee,
    ),
  );
}

// ---------------------------------------------------------------------------
// A club with no manager online still has to answer the phone.
//
// OSM says such a club answers rarely; the community number behind "rarely"
// is unconfirmed, so no percentage is built here. The club answers from its
// own valuation of the man: the bottom of the band the market itself uses
// (game rules §11). That is our number, not a claim about OSM.
// ---------------------------------------------------------------------------

const double clubSellMarkup = 1.05;

/// What a club asks for a player nobody listed: the low end of the market.
int clubValuation(int value) => (value * clubSellMarkup).round();

enum AiAnswer { none, accept, reject }

/// The answer of a club with no manager at the other end. A man with no value
/// on record is not answered at all rather than guessed at.
AiAnswer aiAnswersOffer({required int amount, required int value}) {
  if (value <= 0 || amount <= 0) return AiAnswer.none;
  return amount >= clubValuation(value) ? AiAnswer.accept : AiAnswer.reject;
}
