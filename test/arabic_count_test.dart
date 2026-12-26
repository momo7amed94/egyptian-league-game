import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/fmt.dart';

/// Arabic changes the noun with the number. Every count the game shows has to
/// come out of these helpers, so «فاضل 1 جولات» or «مصاب 2 ماتش» can never
/// reach a frame again.
void main() {
  test('one, two, three to ten, and eleven and up', () {
    expect(arRound(1), 'جولة واحدة');
    expect(arRound(2), 'جولتين');
    expect(arRound(3), '3 جولات');
    expect(arRound(10), '10 جولات');
    expect(arRound(11), '11 جولة');
    expect(arRound(45), '45 جولة');

    expect(arMatch(1), 'ماتش واحد');
    expect(arMatch(2), 'ماتشين');
    expect(arMatch(5), '5 ماتشات');
    expect(arMatch(12), '12 ماتش');

    expect(arPlayer(1), 'لاعب واحد');
    expect(arPlayer(2), 'لاعبين');
    expect(arPlayer(7), '7 لاعبين');
    expect(arPlayer(20), '20 لاعب');

    expect(arDay(1), 'يوم واحد');
    expect(arDay(2), 'يومين');
    expect(arDay(4), '4 أيام');
    expect(arDay(59), '59 يوم');

    expect(arSlot(1), 'خانة واحدة');
    expect(arSlot(2), 'خانتين');
    expect(arSlot(3), '3 خانات');
    expect(arSlot(11), '11 خانة');
  });

  test('a negative count reads like its size', () {
    expect(arRound(-2), 'جولتين');
    expect(arMatch(-11), '-11 ماتش');
  });

  test('the generic helper covers any noun', () {
    expect(
        arCount(1, one: 'هدف واحد', two: 'هدفين', few: 'أهداف', many: 'هدف'),
        'هدف واحد');
    expect(
        arCount(9, one: 'هدف واحد', two: 'هدفين', few: '9 أهداف', many: 'هدف'),
        '9 أهداف');
  });
}
