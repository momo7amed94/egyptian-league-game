import 'package:flutter_test/flutter_test.dart';
import 'package:egypt_engine/cup_draw.dart';

void main() {
  test('٢١ فريق: ٥ مباريات تمهيدية بين ١٢–٢١ و١١ فريق مباشر', () {
    final ranked = [for (var i = 1; i <= 21; i++) i];
    final draw = drawCupOpeningRound(ranked);
    expect(draw.byes, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]);
    expect(draw.ties, hasLength(5));
    expect(draw.ties.first, (12, 21));
    expect(draw.ties.last, (16, 17));
    // ١١ مباشر + ٥ فايزين = ١٦ فريق في دور الـ١٦
    expect(draw.byes.length + draw.ties.length, 16);
    // كل فريق ظاهر مرة واحدة بالظبط
    final all = [...draw.byes, for (final t in draw.ties) ...[t.$1, t.$2]];
    expect(all.toSet(), hasLength(21));
  });
}
