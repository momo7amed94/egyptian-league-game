import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/round_schedule.dart';

void main() {
  final start = DateTime(2026, 12, 20, 9);

  test('nothing is due before the season starts', () {
    expect(
      dueRound(
        seasonStart: start,
        now: DateTime(2026, 12, 23, 20, 59),
        rounds: 34,
        resolved: {},
      ),
      isNull,
    );
  });

  test('the first round is due at kick-off', () {
    expect(
      dueRound(
        seasonStart: start,
        now: DateTime(2026, 12, 23, 21),
        rounds: 34,
        resolved: {},
      ),
      1,
    );
  });

  test('a later round is due once its day comes', () {
    expect(
      dueRound(
        seasonStart: start,
        now: DateTime(2026, 12, 26, 21, 30),
        rounds: 34,
        resolved: {1, 2},
      ),
      3,
    );
  });

  test('a missed night is caught up', () {
    expect(
      dueRound(
        seasonStart: start,
        now: DateTime(2026, 12, 28, 22),
        rounds: 34,
        resolved: {1},
      ),
      2,
    );
  });

  test('nothing is due once the season is played out', () {
    expect(
      dueRound(
        seasonStart: start,
        now: DateTime(2027, 3, 1),
        rounds: 3,
        resolved: {1, 2, 3},
      ),
      isNull,
    );
  });
}
