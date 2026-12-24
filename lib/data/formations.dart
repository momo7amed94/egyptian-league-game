/// Formations and playing styles.
///
/// Every formation carries the real pitch coordinates of its lines, so two
/// formations never look alike. Playing styles declare which formations they
/// suit; the engine turns that into a small bonus or penalty.
library;

import 'tactics.dart';

class Slot {
  final String key;
  final String labelAr;
  final String labelEn;
  final String group; // GK | DEF | MID | FWD
  final double x; // 0 = left touchline, 1 = right
  final double y; // 0 = opponent goal, 1 = own goal
  const Slot(this.key, this.labelAr, this.labelEn, this.group, this.x, this.y);
}

class Formation {
  final String code;
  final String nameAr;
  final String nameEn;
  final List<Slot> slots;
  const Formation(this.code, this.nameAr, this.nameEn, this.slots);
}

// ---------------------------------------------------------------- label rows

List<List<String>> _labels(String kind, int n) {
  List<String> l(String ar, String en) => [ar, en];
  switch (kind) {
    case 'def':
      if (n == 3) return [l('قلب دفاع', 'CB'), l('قلب دفاع', 'CB'), l('قلب دفاع', 'CB')];
      if (n == 6) {
        return [
          l('ظهير أيسر', 'LWB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('ظهير أيمن', 'RWB'),
        ];
      }
      if (n == 5) {
        return [
          l('ظهير أيسر', 'LWB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('ظهير أيمن', 'RWB'),
        ];
      }
      return [l('ظهير أيسر', 'LB'), l('قلب دفاع', 'CB'), l('قلب دفاع', 'CB'), l('ظهير أيمن', 'RB')];
    case 'dm':
      if (n == 1) return [l('وسط مدافع', 'DM')];
      if (n == 2) return [l('وسط مدافع', 'DM'), l('وسط مدافع', 'DM')];
      return [l('وسط مدافع', 'DM'), l('وسط مدافع', 'DM'), l('وسط مدافع', 'DM')];
    case 'mid':
      if (n == 1) return [l('وسط ملعب', 'CM')];
      if (n == 2) return [l('وسط ملعب', 'CM'), l('وسط ملعب', 'CM')];
      if (n == 3) return [l('وسط ملعب', 'CM'), l('وسط ملعب', 'CM'), l('وسط ملعب', 'CM')];
      if (n == 4) {
        return [l('جناح أيسر', 'LM'), l('وسط ملعب', 'CM'), l('وسط ملعب', 'CM'), l('جناح أيمن', 'RM')];
      }
      if (n == 5) {
        return [
          l('جناح أيسر', 'LM'),
          l('وسط ملعب', 'CM'),
          l('وسط مدافع', 'DM'),
          l('وسط ملعب', 'CM'),
          l('جناح أيمن', 'RM'),
        ];
      }
      return [
        l('جناح أيسر', 'LM'),
        l('وسط ملعب', 'CM'),
        l('وسط ملعب', 'CM'),
        l('وسط ملعب', 'CM'),
        l('وسط ملعب', 'CM'),
        l('جناح أيمن', 'RM'),
      ];
    case 'am':
      if (n == 1) return [l('صناعة ألعاب', 'AM')];
      if (n == 2) return [l('صناعة ألعاب', 'AM'), l('صناعة ألعاب', 'AM')];
      if (n == 3) {
        return [l('صناعة أيسر', 'AML'), l('صناعة ألعاب', 'AMC'), l('صناعة أيمن', 'AMR')];
      }
      return [
        l('صناعة أيسر', 'AML'),
        l('صناعة ألعاب', 'AMC'),
        l('صناعة ألعاب', 'AMC'),
        l('صناعة أيمن', 'AMR'),
      ];
    case 'fwd':
      if (n == 5) {
        return [
          l('مهاجم أيسر', 'LF'),
          l('مهاجم', 'ST'),
          l('مهاجم', 'ST'),
          l('مهاجم', 'ST'),
          l('مهاجم أيمن', 'RF'),
        ];
      }
      if (n == 1) return [l('مهاجم صريح', 'ST')];
      if (n == 2) return [l('مهاجم', 'ST'), l('مهاجم', 'ST')];
      if (n == 3) return [l('مهاجم أيسر', 'LW'), l('مهاجم صريح', 'ST'), l('مهاجم أيمن', 'RW')];
      return [
        l('مهاجم أيسر', 'LW'),
        l('مهاجم', 'ST'),
        l('مهاجم', 'ST'),
        l('مهاجم أيمن', 'RW'),
      ];
  }
  return [l('لاعب', 'P')];
}

const Map<String, double> _lineY = {
  'gk': 0.905,
  'def': 0.745,
  'dm': 0.585,
  'mid': 0.475,
  'am': 0.325,
  'fwd': 0.155,
};

const Map<String, String> _lineGroup = {
  'def': 'DEF',
  'dm': 'MID',
  'mid': 'MID',
  'am': 'MID',
  'fwd': 'FWD',
};

Formation _build(String code, String nameAr, String nameEn, List<String> kinds) {
  final slots = <Slot>[
    const Slot('GK', 'حارس مرمى', 'GK', 'GK', 0.5, 0.905),
  ];
  var i = 0;
  for (final kind in kinds) {
    final count = int.parse(kind.split(':').last);
    final base = kind.split(':').first;
    final labels = _labels(base, count);
    final y = _lineY[base] ?? 0.5;
    for (var j = 0; j < count; j++) {
      final x = count == 1
          ? 0.5
          : (count == 2 ? 0.36 + 0.28 * j : 0.10 + 0.80 * j / (count - 1));
      final l = labels[j < labels.length ? j : labels.length - 1];
      slots.add(Slot('S${++i}', l[0], l[1], _lineGroup[base] ?? 'MID', x, y));
    }
  }
  return Formation(code, nameAr, nameEn, slots);
}

/// Every shape the game ships with, in one list: the screens and the sheets
/// are built from it, so adding a shape is one line here.
final List<Formation> formations = [
  _build('4-4-2', '4-4-2', '4-4-2', ['def:4', 'mid:4', 'fwd:2']),
  _build('4-4-1-1', '4-4-1-1', '4-4-1-1', ['def:4', 'mid:4', 'am:1', 'fwd:1']),
  _build('4-3-3', '4-3-3', '4-3-3', ['def:4', 'mid:3', 'fwd:3']),
  _build('4-2-3-1', '4-2-3-1', '4-2-3-1', ['def:4', 'dm:2', 'am:3', 'fwd:1']),
  _build('4-1-4-1', '4-1-4-1', '4-1-4-1', ['def:4', 'dm:1', 'mid:4', 'fwd:1']),
  _build('4-3-1-2', '4-3-1-2', '4-3-1-2', ['def:4', 'mid:3', 'am:1', 'fwd:2']),
  _build('4-1-2-1-2', '4-1-2-1-2', '4-1-2-1-2', ['def:4', 'dm:1', 'mid:2', 'am:1', 'fwd:2']),
  _build('4-2-2-2', '4-2-2-2', '4-2-2-2', ['def:4', 'dm:2', 'am:2', 'fwd:2']),
  _build('4-2-4', '4-2-4', '4-2-4', ['def:4', 'dm:2', 'fwd:4']),
  _build('4-5-1', '4-5-1', '4-5-1', ['def:4', 'mid:5', 'fwd:1']),
  _build('3-5-2', '3-5-2', '3-5-2', ['def:3', 'mid:5', 'fwd:2']),
  _build('3-4-3', '3-4-3', '3-4-3', ['def:3', 'mid:4', 'fwd:3']),
  _build('3-4-1-2', '3-4-1-2', '3-4-1-2', ['def:3', 'mid:4', 'am:1', 'fwd:2']),
  _build('3-4-2-1', '3-4-2-1', '3-4-2-1', ['def:3', 'mid:4', 'am:2', 'fwd:1']),
  _build('3-6-1', '3-6-1', '3-6-1', ['def:3', 'mid:6', 'fwd:1']),
  _build('5-3-2', '5-3-2', '5-3-2', ['def:5', 'mid:3', 'fwd:2']),
  _build('5-4-1', '5-4-1', '5-4-1', ['def:5', 'mid:4', 'fwd:1']),
  _build('5-2-3', '5-2-3', '5-2-3', ['def:5', 'dm:2', 'fwd:3']),
  _build('5-2-2-1', '5-2-2-1', '5-2-2-1', ['def:5', 'dm:2', 'am:2', 'fwd:1']),
  _build('3-2-4-1', '3-2-4-1', '3-2-4-1', ['def:3', 'dm:2', 'am:4', 'fwd:1']),
  _build('3-3-3-1', '3-3-3-1', '3-3-3-1', ['def:3', 'mid:3', 'am:3', 'fwd:1']),
  _build('4-1-3-2', '4-1-3-2', '4-1-3-2', ['def:4', 'dm:1', 'mid:3', 'fwd:2']),
  _build('4-2-1-3', '4-2-1-3', '4-2-1-3', ['def:4', 'dm:2', 'am:1', 'fwd:3']),
  _build('5-3-1-1', '5-3-1-1', '5-3-1-1', ['def:5', 'mid:3', 'am:1', 'fwd:1']),
  // The four shapes the rules document names (قسم ٢٠، جدول ٢) and the game
  // did not ship yet.
  _build('6-3-1', '6-3-1', '6-3-1', ['def:6', 'mid:3', 'fwd:1']),
  _build('3-2-5', '3-2-5', '3-2-5', ['def:3', 'dm:2', 'fwd:5']),
  _build('3-3-4', '3-3-4', '3-3-4', ['def:3', 'mid:3', 'fwd:4']),
  _build('3-3-2-2', '3-3-2-2', '3-3-2-2', ['def:3', 'mid:3', 'am:2', 'fwd:2']),
];

Formation formationFor(String code) =>
    formations.firstWhere((f) => f.code == code, orElse: () => formations[3]);

// ---------------------------------------------------------------- play styles

/// How well the plan in hand sits with a shape: 1.0 for the shapes the plan
/// is built for, 0.5 otherwise. Never negative — قرار محمد (٢٤ ديسمبر ٢٠٢٦):
/// مفيش خطة بتخصم، كل خطة بتضيف. الخطة والأسلوب حاجة واحدة (قراره: «الخطة هي
/// الأسلوب، التشكيل مختلف أصلًا»).
double planFitScore(String planId, String formationCode) {
  final p = gamePlanFor(planId);
  return p.goodFormations.contains(formationCode) ? 1.0 : 0.5;
}
