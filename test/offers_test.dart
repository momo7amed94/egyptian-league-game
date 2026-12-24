import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/transfers.dart';

void main() {
  Offer bid({
    String id = 'o1',
    int from = 2,
    int to = 5,
    int amount = 1000000,
    int? by,
    OfferStatus status = OfferStatus.open,
  }) => Offer(
    id: id,
    playerId: 'p1',
    fromClubId: from,
    toClubId: to,
    amount: amount,
    proposedByClubId: by ?? from,
    status: status,
  );

  test('an open offer holds nothing: the whole balance stays available', () {
    final offers = [
      bid(id: 'a', amount: 300),
      bid(id: 'b', amount: 200),
      bid(id: 'c', amount: 900, status: OfferStatus.rejected),
      bid(id: 'd', amount: 500, from: 9),
    ];
    expect(availableToOffer(clubId: 2, budget: 1000, offers: offers), 1000);
  });

  test('a manager can offer up to his whole balance, held or not', () {
    // One offer is already open for 600; the money is still there to offer.
    final offers = [bid(id: 'a', amount: 600)];
    final fits = canPlaceOffer(
      fromClubId: 2,
      toClubId: 5,
      amount: 1000,
      budget: 1000,
      offers: offers,
      buyerSquadSize: 20,
    );
    expect(fits.ok, isTrue);

    final over = canPlaceOffer(
      fromClubId: 2,
      toClubId: 5,
      amount: 1001,
      budget: 1000,
      offers: offers,
      buyerSquadSize: 20,
    );
    expect(over.rejection, OfferRejection.overAvailable);
  });

  test('no offer on your own player, no free squad place, no zero', () {
    expect(
      canPlaceOffer(
        fromClubId: 5,
        toClubId: 5,
        amount: 100,
        budget: 1000,
        offers: const [],
        buyerSquadSize: 20,
      ).rejection,
      OfferRejection.ownPlayer,
    );
    expect(
      canPlaceOffer(
        fromClubId: 2,
        toClubId: 5,
        amount: 0,
        budget: 1000,
        offers: const [],
        buyerSquadSize: 20,
      ).rejection,
      OfferRejection.badAmount,
    );
    expect(
      canPlaceOffer(
        fromClubId: 2,
        toClubId: 5,
        amount: 100,
        budget: 1000,
        offers: const [],
        buyerSquadSize: 50,
      ).rejection,
      OfferRejection.squadFull,
    );
  });

  test('a counter keeps the same two clubs and swaps who has to answer', () {
    final first = bid(id: 'o1', amount: 800000);
    final back = counterOffer(
      from: first,
      clubId: first.toClubId,
      amount: 1200000,
      id: 'o1c',
    );
    expect(back.fromClubId, first.fromClubId); // the buyer still pays
    expect(back.toClubId, first.toClubId);
    expect(back.amount, 1200000);
    expect(back.parentId, 'o1');
    expect(back.answererClubId, first.fromClubId);
    expect(first.answererClubId, first.toClubId);
    // the club that proposed the number cannot answer it
    expect(
      canAnswerOffer(
        offer: back,
        clubId: back.toClubId,
        budget: 5000000,
        offers: const [],
        answererSquadSize: 25,
        sellerOwnsPlayer: true,
      ).rejection,
      OfferRejection.notAddressedToMe,
    );
    expect(
      canAnswerOffer(
        offer: back,
        clubId: back.fromClubId,
        budget: 5000000,
        offers: const [],
        answererSquadSize: 25,
        sellerOwnsPlayer: true,
      ).ok,
      isTrue,
    );
  });

  test('an offer carries no clock: it stays open until somebody answers', () {
    final o = bid();
    expect(o.status, OfferStatus.open);
    expect(o.round, 0);
    final kept = Offer.decode(o.encode());
    expect(kept, isNotNull);
    expect(kept!.id, o.id);
    expect(kept.amount, o.amount);
    expect(kept.proposedByClubId, o.proposedByClubId);
    expect(kept.status, OfferStatus.open);
  });

  test('a buying club answering a counter must still have the money', () {
    final first = bid(id: 'o1', amount: 600);
    final back = counterOffer(
      from: first,
      clubId: first.toClubId,
      amount: 800,
      id: 'o1c',
    );
    // The other open offer holds nothing, but the balance is 1000: the counter
    // at 800 fits, a counter at 1200 does not.
    final others = [bid(id: 'o2', amount: 300), back];
    expect(
      canAnswerOffer(
        offer: back,
        clubId: back.fromClubId,
        budget: 1000,
        offers: others,
        answererSquadSize: 20,
        sellerOwnsPlayer: true,
      ).ok,
      isTrue,
    );
    final tooBig = counterOffer(
      from: first,
      clubId: first.toClubId,
      amount: 1200,
      id: 'o1d',
    );
    expect(
      canAnswerOffer(
        offer: tooBig,
        clubId: tooBig.fromClubId,
        budget: 1000,
        offers: [bid(id: 'o2', amount: 300), tooBig],
        answererSquadSize: 20,
        sellerOwnsPlayer: true,
      ).rejection,
      OfferRejection.overAvailable,
    );
  });

  test('an agreed offer pays the seller, takes the agent cut, moves the man', () {
    final agreed = bid(amount: 1000000, status: OfferStatus.open);
    final out = settleOffer(
      offer: agreed,
      buyerBudget: 4000000,
      sellerBudget: 1000000,
      buyerSquadSize: 22,
      sellerSquadSize: 24,
      sellerOwnsPlayer: true,
    );
    expect(out.accepted, isTrue);
    final r = out.receipt!;
    expect(r.price, 1000000);
    expect(r.agentFee, (1000000 * 0.1).round());
    expect(r.sellerProceeds, 1000000 - r.agentFee);
    expect(r.buyerBudgetAfter, 3000000);
    expect(r.sellerBudgetAfter, 1000000 + r.sellerProceeds);
    expect(r.buyerClubId, agreed.fromClubId);
    expect(r.sellerClubId, agreed.toClubId);
  });

  test('an offer on a man who already left cannot be settled', () {
    final out = settleOffer(
      offer: bid(),
      buyerBudget: 4000000,
      sellerBudget: 1000000,
      buyerSquadSize: 22,
      sellerSquadSize: 24,
      sellerOwnsPlayer: false,
    );
    expect(out.accepted, isFalse);
    expect(out.rejection, TransferRejection.notOwner);
  });

  test('two offers accepted at once cannot put a club in the red', () {
    // 1000 in the bank, two open offers of 600 each: either one fits alone,
    // both together do not.
    final first = bid(id: 'o1', amount: 600, to: 5);
    final second = bid(id: 'o2', amount: 600, to: 7);

    final one = settleOffer(
      offer: first,
      buyerBudget: 1000,
      sellerBudget: 0,
      buyerSquadSize: 20,
      sellerSquadSize: 24,
      sellerOwnsPlayer: true,
    );
    expect(one.accepted, isTrue);
    final left = one.receipt!.buyerBudgetAfter;
    expect(left, 400);

    // The second is now checked against what is actually left, with its own
    // reservation taken out of the sum.
    // The settled offer is closed now, so it holds nothing any more.
    final after = [first.copyWith(status: OfferStatus.accepted), second];
    final free = availableToOffer(
      clubId: 2,
      budget: left,
      offers: after,
      except: {'o2'},
    );
    expect(free, 400);
    final two = settleOffer(
      offer: second,
      buyerBudget: left,
      sellerBudget: 0,
      buyerSquadSize: 21,
      sellerSquadSize: 24,
      sellerOwnsPlayer: true,
    );
    expect(two.accepted, isFalse);
    expect(two.rejection, TransferRejection.noFunds);
    // A buying club only ever answers a counter, and that is where the same
    // free-money check runs: here the seller's yes cannot be paid.
    final counter = counterOffer(
      from: second,
      clubId: second.toClubId,
      amount: 600,
      id: 'o2c',
    );
    expect(
      canAnswerOffer(
        offer: counter,
        clubId: 2,
        budget: left,
        offers: [...after, counter],
        answererSquadSize: 21,
        sellerOwnsPlayer: true,
      ).rejection,
      OfferRejection.overAvailable,
    );
  });

  test('a closed offer answers nothing', () {
    final closed = bid(status: OfferStatus.withdrawn);
    expect(
      canAnswerOffer(
        offer: closed,
        clubId: closed.toClubId,
        budget: 1000,
        offers: const [],
        answererSquadSize: 20,
        sellerOwnsPlayer: true,
      ).rejection,
      OfferRejection.alreadyClosed,
    );
    expect(
      settleOffer(
        offer: closed,
        buyerBudget: 1000,
        sellerBudget: 0,
        buyerSquadSize: 20,
        sellerSquadSize: 20,
        sellerOwnsPlayer: true,
      ).accepted,
      isFalse,
    );
  });

  test('a club with no manager answers from its own valuation, no dice', () {
    // Nothing here is a percentage: the same offer always gets the same
    // answer, and the number comes from the market's own low end.
    expect(clubValuation(1000000), 1050000);
    expect(aiAnswersOffer(amount: 1100000, value: 1000000), AiAnswer.accept);
    expect(aiAnswersOffer(amount: 1049999, value: 1000000), AiAnswer.reject);
    expect(aiAnswersOffer(amount: 9000000, value: 0), AiAnswer.none);
    expect(aiAnswersOffer(amount: 0, value: 1000000), AiAnswer.none);
  });
}
