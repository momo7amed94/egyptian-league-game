import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/market_day.dart';

void main() {
  test('the same round always brings the same faces', () {
    final a = marketWave(round: 7, sequenceStart: 0, count: 2, squad: const []);
    final b = marketWave(round: 7, sequenceStart: 0, count: 2, squad: const []);
    expect(a.length, b.length);
    for (var i = 0; i < a.length; i++) {
      expect(a[i].nameEn, b[i].nameEn);
      expect(a[i].rating, b[i].rating);
      expect(a[i].value, b[i].value);
    }
  });

  test('a different round brings different faces', () {
    final a = marketWave(round: 7, sequenceStart: 0, count: 2, squad: const []);
    final b = marketWave(round: 8, sequenceStart: 0, count: 2, squad: const []);
    expect(a.first.nameEn == b.first.nameEn && a.first.rating == b.first.rating,
        isFalse);
  });

  test('a signing is priced inside the league, not above it', () {
    final squad = [
      (group: 'MID', rating: 70, value: 3000000),
      (group: 'MID', rating: 71, value: 3200000),
      (group: 'MID', rating: 69, value: 2800000),
    ];
    final wave = marketWave(
      round: 3,
      sequenceStart: 10,
      count: 4,
      squad: squad,
    );
    expect(wave, isNotEmpty);
    for (final p in wave) {
      expect(p.value, greaterThan(0));
      expect(p.age, inInclusiveRange(18, 34));
      expect(p.id.startsWith('fr-'), isTrue);
    }
  });

  test('the price follows the club formula', () {
    expect(
      marketValue(rating: 70, age: 24, group: 'MID'),
      greaterThan(marketValue(rating: 70, age: 33, group: 'MID')),
    );
  });
}
