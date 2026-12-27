import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // محمد، ٢٨ ديسمبر ٢٠٢٦: النسخة التلاتة من نفس الشكل لازم تفرق في الأرقام —
  // «ارتكاز» وسط أقوى دفاعًا وأضعف هجومًا، و«وسط مهاجم» العكس.
  test('every version of a shape leans its own way', () async {
    final s = AppState.I;
    await s.loadDemo();
    final club = s.club!;
    s.setFormation('4-4-2');
    s.lineup.clear();
    s.fillLineupByPosition();

    final base = s.lineStrengthsFor(club, human: true, shape: '4-4-2');
    final dm = s.lineStrengthsFor(club, human: true, shape: '4-4-2|dm');
    final am = s.lineStrengthsFor(club, human: true, shape: '4-4-2|am');

    expect(dm.def, greaterThan(base.def), reason: 'الارتكاز يقوّي الدفاع');
    expect(dm.att, lessThan(base.att), reason: 'الارتكاز يضعّف الهجوم');
    expect(am.att, greaterThan(base.att), reason: 'وسط مهاجم يقوّي الهجوم');
    expect(am.def, lessThan(base.def), reason: 'وسط مهاجم يضعّف الدفاع');

    // The sheet prints one row per version: no two rows may look the same.
    final rows = [base, dm, am]
        .map((l) => '${l.def.toStringAsFixed(1)}/${l.mid.toStringAsFixed(1)}/'
            '${l.att.toStringAsFixed(1)}')
        .toSet();
    expect(rows.length, 3, reason: 'النسخ التلاتة لازم يبان بينها فرق');
  });
}
