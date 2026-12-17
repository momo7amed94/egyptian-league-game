import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/engine/promotion.dart';

void main() {
  final table = [for (var i = 1; i <= 21; i++) i];
  final pool = [101, 102, 103, 104, 105, 106, 107, 108, 109, 110];

  test('the bottom four go down and four come up', () {
    final r = rolloverSeason(
        tableOrder: table, poolIds: pool, userClubId: 1, seed: 5);
    expect(r.relegated, [18, 19, 20, 21]);
    expect(r.promoted.length, 4);
    expect(r.clubs.length, 21);
    for (final id in r.relegated) {
      expect(r.clubs.contains(id), isFalse);
    }
    for (final id in r.promoted) {
      expect(r.clubs.contains(id), isTrue);
    }
  });

  test('the manager club is never relegated out of the league', () {
    final r = rolloverSeason(
        tableOrder: table, poolIds: pool, userClubId: 21, seed: 5);
    expect(r.relegated.contains(21), isFalse);
    expect(r.relegated, [17, 18, 19, 20]);
    expect(r.clubs.length, 21);
    expect(r.clubs.contains(21), isTrue);
  });

  test('the same season always promotes the same four', () {
    final a = rolloverSeason(
        tableOrder: table, poolIds: pool, userClubId: 7, seed: 42);
    final b = rolloverSeason(
        tableOrder: table, poolIds: pool, userClubId: 7, seed: 42);
    expect(a.promoted, b.promoted);
  });

  test('a new season promotes a different four', () {
    final a = rolloverSeason(
        tableOrder: table, poolIds: pool, userClubId: 7, seed: 42);
    final b = rolloverSeason(
        tableOrder: table, poolIds: pool, userClubId: 7, seed: 43);
    expect(a.promoted == b.promoted, isFalse);
  });

  test('the league keeps its order, with promoted clubs taking the slots', () {
    final r = rolloverSeason(
        tableOrder: table, poolIds: pool, userClubId: 7, seed: 9);
    expect(r.clubs.take(17).toList(), table.take(17).toList());
    expect(r.clubs.sublist(17), r.promoted);
  });
}
