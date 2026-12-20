import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/game_repository.dart';

void main() {
  test('a listing sends exactly the fields the server rules check', () {
    expect(
      GameRepository.listingPayload(clubId: 4, askPrice: 900000, round: 12),
      {
        'seller_club_id': 4,
        'ask_price': 900000,
        'listed_round': 12,
        'sold': false,
      },
    );
  });

  test(
    'a purchase request sends exactly the fields the server rules check',
    () {
      expect(
        GameRepository.intentPayload(
          playerId: 'p1',
          clubId: 4,
          uid: 'u1',
          price: 900000,
        ),
        {
          'player_id': 'p1',
          'buyer_club_id': 4,
          'buyer_uid': 'u1',
          'price': 900000,
          'status': 'open',
        },
      );
    },
  );

  test('a club document carries its balance and its squad', () {
    expect(
      GameRepository.clubPayload(budget: 45000000, playerIds: ['p1', 'p2']),
      {
        'budget': 45000000,
        'player_ids': ['p1', 'p2'],
      },
    );
  });
}
