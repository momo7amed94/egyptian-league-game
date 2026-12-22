import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/market_day.dart';

void main() {
  test('المبيع بيتعوّض و١٨٪ من الباقي بيتغير كل جولة', () {
    final r = marketRoundRefresh(listed: 12, sold: 2);
    expect(r.sold, 2, reason: 'كل مبيع بيتعوّض بواحد جديد');
    expect(r.fresh, 2, reason: '١٨٪ من ١٠ الباقيين = ١٫٨ ← ٢');
    expect(r.total, 4);
  });

  test('قائمة فاضية مالهاش تحديث', () {
    expect(marketRoundRefresh(listed: 0, sold: 0).total, 0);
  });

  test('لو كله اتباع، مفيش نسبة على الفاضي', () {
    final r = marketRoundRefresh(listed: 5, sold: 5);
    expect(r.fresh, 0);
    expect(r.sold, 5);
  });
}
