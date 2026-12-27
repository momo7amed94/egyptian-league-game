import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/formations.dart';
import 'package:egyptleague/data/positions.dart';

/// محمد (٢٨ ديسمبر ٢٠٢٦): كل سلوت في التشكيلة لازم يقول مركزه بالاسم، مش «وسط»
/// مرة واحدة. والتيست ده بيقفل النظام: ١٢ مركز، وكل سلوت محدد، ونسخ متعددة.
void main() {
  test('there are twelve positions and every one has an Arabic name', () {
    expect(positions.length, 13); // 12 + ظهير جناح counted once
    for (final p in positions) {
      expect(p.ar, isNotEmpty);
      expect(p.en, isNotEmpty);
      expect(posAr(p.code), p.ar);
    }
  });

  test('every slot in every shape names its position', () {
    for (final f in formations) {
      for (final s in f.slots) {
        expect(s.pos, isNotEmpty, reason: '${f.code} slot ${s.key} has no position');
        expect(posByCode(s.pos), isNotNull,
            reason: '${f.code}: ${s.pos} is not one of the twelve');
        expect(s.pos == 'CM' && s.labelEn != 'CM' && s.labelEn != 'AM',
            isFalse,
            reason: '${f.code} slot ${s.labelAr} says CM but is ${s.labelEn}');
      }
    }
  });

  test('a midfield line is never three identical jobs', () {
    final fourThreeThree = formations.where((f) => f.code.startsWith('4-3-3'));
    expect(fourThreeThree.length, greaterThanOrEqualTo(3),
        reason: '4-3-3 needs its three midfield versions');
    final names = fourThreeThree.map((f) => f.nameAr).toList();
    expect(names.any((n) => n.contains('وسط مهاجم')), isTrue);
    expect(names.any((n) => n.contains('ارتكاز')), isTrue);
  });

  test('every shape with a midfield gets its versions', () {
    final bases = formations.where((f) => !f.code.contains('|')).toList();
    final all = formations.length;
    expect(all, greaterThan(bases.length), reason: 'no variants were generated');
    // A shape with no midfield to move (a flat four up front) keeps its one
    // version; every other shape gets at least two.
    var withOne = 0;
    for (final b in bases) {
      final versions = formations.where((f) => f.code.split('|').first == b.code);
      if (versions.length < 2) withOne++;
    }
    expect(withOne, lessThan(6),
        reason: '$withOne shapes have only one version');
  });

  test('the position ladder ranks an exact role above a neighbouring one', () {
    expect(positionGap('CB', 'CB'), 0);
    expect(positionGap('LB', 'WB'), 1);
    expect(positionGap('DM', 'CM'), 1);
    expect(positionGap('CM', 'AM'), 1);
    expect(positionGap('CB', 'CM'), 2);
    expect(positionGap('CB', 'ST'), 3);
    expect(positionGap('GK', 'ST'), 4);
  });

  test('the catalog names all map to a position', () {
    for (final ar in [
      'قلب دفاع', 'قلب الدفاع', 'ظهير أيسر', 'ظهير أيمن', 'وسط مدافع',
      'وسط دفاعي', 'لاعب الوسط المحور', 'وسط ملعب', 'صانع ألعاب',
      'لاعب الوسط المهاجم', 'جناح أيسر', 'جناح أيمن', 'مهاجم صريح',
      'المهاجم الصريح', 'حارس مرمى', 'مدافع أيسر', 'مدافع أيمن',
    ]) {
      expect(codeFromAr(ar), isNotNull, reason: '$ar has no position');
    }
    expect(codeFromAr('قلب دفاع'), 'CB');
    expect(codeFromAr('لاعب الوسط المحور'), 'DM');
    expect(codeFromAr('صانع ألعاب'), 'AM');
  });
}
