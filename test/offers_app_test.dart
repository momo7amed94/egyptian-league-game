import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/data/models.dart';
import 'package:egypt_engine/transfers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> fresh() async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 20000000;
    return s;
  }

  Player otherPlayer(AppState s) =>
      s.clubs.firstWhere((c) => c.id != s.club!.id).players.first;

  test('an offer is a number, not a payment: nothing leaves the account', () async {
    final s = await fresh();
    final p = otherPlayer(s);
    final before = s.budget;
    final low = (s.marketValue(p) * 0.5).round();
    final res = await s.placeOffer(p, low);
    // The club at the other end values him at the market's low end and says no.
    expect(res, 'REJECT');
    expect(s.budget, before);
    expect(s.club!.players.any((x) => x.id == p.id), isFalse);
    expect(s.offers.last.status, OfferStatus.rejected);
  });

  test('a number the other club accepts buys the player and moves the money', () async {
    final s = await fresh();
    final p = otherPlayer(s);
    final before = s.budget;
    final amount = clubValuation(s.marketValue(p));
    final res = await s.placeOffer(p, amount);
    expect(res, 'DONE');
    expect(s.club!.players.any((x) => x.id == p.id), isTrue);
    expect(s.budget, before - amount);
    expect(s.offers.last.status, OfferStatus.accepted);
    expect(s.outgoingOffers, isEmpty);
  });

  test('open offers hold money so it cannot be promised twice', () async {
    final s = await fresh();
    final me = s.club!;
    final p = otherPlayer(s);
    final held = (s.budget * 0.7).round();
    s.offers.add(
      Offer(
        id: 'held',
        playerId: p.id,
        fromClubId: me.id,
        toClubId: s.clubs.firstWhere((c) => c.id != me.id).id,
        amount: held,
        proposedByClubId: me.id,
      ),
    );
    expect(s.reservedMoney, held);
    expect(s.availableMoney, s.budget - held);

    final tooMuch = await s.placeOffer(p, s.availableMoney + 1);
    expect(tooMuch, 'MONEY');

    final fits = await s.placeOffer(p, s.availableMoney);
    expect(fits, isNot('MONEY'));
  });

  test('pulling a number back frees the money at once', () async {
    final s = await fresh();
    final me = s.club!;
    final p = otherPlayer(s);
    final held = (s.budget * 0.4).round();
    final offer = Offer(
      id: 'mine',
      playerId: p.id,
      fromClubId: me.id,
      toClubId: s.clubs.firstWhere((c) => c.id != me.id).id,
      amount: held,
      proposedByClubId: me.id,
    );
    s.offers.add(offer);
    expect(s.availableMoney, s.budget - held);
    expect(s.withdrawOffer(offer), 'WITHDRAWN');
    expect(s.availableMoney, s.budget);
    expect(s.outgoingOffers, isEmpty);
  });

  test('the owner of the player answers an incoming number', () async {
    final s = await fresh();
    final me = s.club!;
    final mine = me.players.first;
    final rival = s.clubs.firstWhere((c) => c.id != me.id);
    final amount = clubValuation(s.marketValue(mine));
    final before = s.budget;

    final incoming = Offer(
      id: 'in1',
      playerId: mine.id,
      fromClubId: rival.id,
      toClubId: me.id,
      amount: amount,
      proposedByClubId: rival.id,
    );
    s.offers.add(incoming);
    expect(s.incomingOffers.map((o) => o.id), contains('in1'));

    expect(s.acceptOffer(incoming), 'DONE');
    expect(me.players.any((x) => x.id == mine.id), isFalse);
    expect(rival.players.any((x) => x.id == mine.id), isTrue);
    expect(s.budget, before + amount - (amount * 0.1).round());
  });

  test('a rejection leaves the player where he is', () async {
    final s = await fresh();
    final me = s.club!;
    final mine = me.players.first;
    final rival = s.clubs.firstWhere((c) => c.id != me.id);
    final incoming = Offer(
      id: 'in2',
      playerId: mine.id,
      fromClubId: rival.id,
      toClubId: me.id,
      amount: clubValuation(s.marketValue(mine)),
      proposedByClubId: rival.id,
    );
    s.offers.add(incoming);
    final before = s.budget;
    expect(s.rejectOffer(incoming), 'REJECT');
    expect(me.players.any((x) => x.id == mine.id), isTrue);
    expect(s.budget, before);
    expect(s.incomingOffers, isEmpty);
  });

  test('a counter puts the owner own number on the table', () async {
    final s = await fresh();
    final me = s.club!;
    final mine = me.players.first;
    final rival = s.clubs.firstWhere((c) => c.id != me.id);
    final value = s.marketValue(mine);
    final incoming = Offer(
      id: 'in3',
      playerId: mine.id,
      fromClubId: rival.id,
      toClubId: me.id,
      amount: (value * 0.5).round(),
      proposedByClubId: rival.id,
    );
    s.offers.add(incoming);
    final before = s.budget;
    // The owner names his own price; the buying club pays what he asked.
    final minePrice = (value * 1.2).round();
    expect(s.counterOfferWith(incoming, minePrice), 'DONE');
    expect(me.players.any((x) => x.id == mine.id), isFalse);
    expect(rival.players.any((x) => x.id == mine.id), isTrue);
    expect(s.budget, before + minePrice - (minePrice * 0.1).round());
    final chain = s.offers.firstWhere((o) => o.parentId == 'in3');
    expect(chain.amount, minePrice);
    expect(chain.proposedByClubId, me.id);
    expect(chain.status, OfferStatus.accepted);
  });

  playerPageTests();

  test('buying outright and negotiating cannot both land on one player', () async {
    final s = await fresh();
    final p = otherPlayer(s);
    final me = s.club!;
    s.offers.add(
      Offer(
        id: 'open1',
        playerId: p.id,
        fromClubId: me.id,
        toClubId: s.clubs.firstWhere((c) => c.id != me.id).id,
        amount: (s.marketValue(p) * 0.6).round(),
        proposedByClubId: me.id,
      ),
    );
    // The player is listed too: buying him outright closes the open number.
    final listing = Listing(p.id, s.clubs.firstWhere((c) => c.id != me.id).id, s.marketValue(p), 3);
    s.budget = 90000000;
    expect(s.makeOffer(listing), 'DONE');
    s.pruneOffers();
    expect(s.outgoingOffers, isEmpty);
    expect(s.liveOfferFor(p.id), isNull);
  });
}

void playerPageTests() {
  test('a player page can offer, and can buy only when there is a price',
      () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 90000000;
    s.offers.clear();
    final rival = s.clubs.firstWhere((c) => c.id != s.club!.id);
    final p = rival.players.first;

    expect(s.isMine(p.id), isFalse);
    expect(s.listingFor(p.id), isNull);
    // nobody put a price on him, so there is nothing to buy outright
    expect(await s.buyListed(p), 'NOT_LISTED');
    // an offer is always possible on another club's player
    expect(await s.placeOffer(p, clubValuation(s.marketValue(p))), 'DONE');
    expect(s.club!.players.any((x) => x.id == p.id), isTrue);

    // once he is mine there is neither an offer nor a purchase to make
    expect(s.isMine(p.id), isTrue);
    expect(await s.buyListed(p), 'MINE');
  });

  test('a listed player is bought at his listed price from his page', () async {
    final s = AppState.I;
    await s.loadDemo();
    s.budget = 90000000;
    s.offers.clear();
    final rival = s.clubs.firstWhere((c) => c.id != s.club!.id);
    final p = rival.players.first;
    final price = s.marketValue(p);
    s.market.add(Listing(p.id, rival.id, price, 3));
    expect(s.listingFor(p.id), isNotNull);
    final before = s.budget;
    expect(await s.buyListed(p), 'DONE');
    expect(s.budget, before - price);
    expect(s.club!.players.any((x) => x.id == p.id), isTrue);
  });
}
