import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/market_day.dart';

void main() {
  test('٩ محاكاكات في اليوم، أوقات مختلفة ومرتبة وثابتة لنفس اليوم', () {
    final day = DateTime(2026, 12, 22);
    final times = marketSimTimes(day);
    expect(times, hasLength(9));
    expect(times, orderedEquals([...times]..sort()));
    expect(times.map((t) => t.day).toSet(), {22});
    expect(marketSimTimes(day), times, reason: 'نفس اليوم = نفس الأوقات');
  });

  test('السعر بينزل ٢٪ مع كل محاكاة', () {
    expect(marketPriceAfter(basePrice: 100000, value: 50000, sims: 0), 100000);
    expect(marketPriceAfter(basePrice: 100000, value: 50000, sims: 1), 98000);
    expect(marketPriceAfter(basePrice: 100000, value: 50000, sims: 2), 96040);
  });

  test('السعر ما بينزلش تحت ٠٫٧٥× القيمة', () {
    expect(marketPriceAfter(basePrice: 100000, value: 100000, sims: 40), 75000);
  });

  test('عدّاد المحاكاكات بيزيد مع الوقت', () {
    final day = DateTime(2026, 12, 22);
    final times = marketSimTimes(day);
    expect(marketSimsElapsed(day, times.first.subtract(const Duration(minutes: 1))), 0);
    expect(marketSimsElapsed(day, times.first.add(const Duration(minutes: 1))), 1);
    expect(marketSimsElapsed(day, times.last.add(const Duration(minutes: 1))), 9);
  });
}
