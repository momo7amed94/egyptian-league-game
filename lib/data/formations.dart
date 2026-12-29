/// Formations and playing styles.
///
/// Every formation carries the real pitch coordinates of its lines, so two
/// formations never look alike. Playing styles declare which formations they
/// suit; the engine turns that into a small bonus or penalty.
library;

import 'positions.dart';
import 'tactics.dart';

class Slot {
  final String key;
  final String labelAr;
  final String labelEn;
  final String group; // GK | DEF | MID | FWD

  /// The one position this slot asks for (GK, CB, LB, WB, DM, CM, AM, LM, RM,
  /// LW, RW, ST). A slot is never just «وسط» — it says which midfield job.
  final String pos;
  final double x; // 0 = left touchline, 1 = right
  final double y; // 0 = opponent goal, 1 = own goal
  const Slot(this.key, this.labelAr, this.labelEn, this.group, this.x, this.y,
      {String? pos})
      : pos = pos ?? 'CM';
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
          l('ظهير جناح أيسر', 'LWB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('ظهير جناح أيمن', 'RWB'),
        ];
      }
      if (n == 5) {
        return [
          l('ظهير جناح أيسر', 'LWB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('قلب دفاع', 'CB'),
          l('ظهير جناح أيمن', 'RWB'),
        ];
      }
      return [l('ظهير أيسر', 'LB'), l('قلب دفاع', 'CB'), l('قلب دفاع', 'CB'), l('ظهير أيمن', 'RB')];
    case 'dm':
      if (n == 1) return [l('ارتكاز', 'DM')];
      if (n == 2) return [l('ارتكاز', 'DM'), l('ارتكاز', 'DM')];
      return [l('ارتكاز', 'DM'), l('ارتكاز', 'DM'), l('ارتكاز', 'DM')];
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
          l('ارتكاز', 'DM'),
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
      if (n == 1) return [l('وسط مهاجم', 'AM')];
      if (n == 2) return [l('وسط مهاجم', 'AM'), l('وسط مهاجم', 'AM')];
      if (n == 3) {
        return [l('جناح أيسر', 'AML'), l('وسط مهاجم', 'AMC'), l('جناح أيمن', 'AMR')];
      }
      return [
        l('جناح أيسر', 'AML'),
        l('وسط مهاجم', 'AMC'),
        l('وسط مهاجم', 'AMC'),
        l('جناح أيمن', 'AMR'),
      ];
    case 'fwd':
      if (n == 5) {
        return [
          l('جناح أيسر', 'LF'),
          l('مهاجم صريح', 'ST'),
          l('مهاجم صريح', 'ST'),
          l('مهاجم صريح', 'ST'),
          l('جناح أيمن', 'RF'),
        ];
      }
      if (n == 1) return [l('مهاجم صريح', 'ST')];
      if (n == 2) return [l('مهاجم صريح', 'ST'), l('مهاجم صريح', 'ST')];
      if (n == 3) return [l('جناح أيسر', 'LW'), l('مهاجم صريح', 'ST'), l('جناح أيمن', 'RW')];
      return [
        l('جناح أيسر', 'LW'),
        l('مهاجم صريح', 'ST'),
        l('مهاجم صريح', 'ST'),
        l('جناح أيمن', 'RW'),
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
    const Slot('GK', 'حارس مرمى', 'GK', 'GK', 0.5, 0.905, pos: 'GK'),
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
      final code = codeFromEn(l[1]) ??
          codeFromAr(l[0]) ??
          (base == 'fwd' ? 'ST' : (base == 'def' ? 'CB' : 'CM'));
      slots.add(Slot('S${++i}', l[0], l[1], _lineGroup[base] ?? 'MID', x, y,
          pos: code));
    }
  }
  return Formation(code, nameAr, nameEn, slots);
}

/// Every shape the game ships with, in one list: the screens and the sheets
/// are built from it, so adding a shape is one line here.
final List<Formation> formations = [
  ..._variants('4-4-2', '4-4-2', '4-4-2', ['def:4', 'mid:4', 'fwd:2']),
  ..._variants('4-4-1-1', '4-4-1-1', '4-4-1-1', ['def:4', 'mid:4', 'am:1', 'fwd:1']),
  ..._variants('4-3-3', '4-3-3', '4-3-3', ['def:4', 'mid:3', 'fwd:3']),
  ..._variants('4-2-3-1', '4-2-3-1', '4-2-3-1', ['def:4', 'dm:2', 'am:3', 'fwd:1']),
  ..._variants('4-1-4-1', '4-1-4-1', '4-1-4-1', ['def:4', 'dm:1', 'mid:4', 'fwd:1']),
  ..._variants('4-3-1-2', '4-3-1-2', '4-3-1-2', ['def:4', 'mid:3', 'am:1', 'fwd:2']),
  ..._variants('4-1-2-1-2', '4-1-2-1-2', '4-1-2-1-2', ['def:4', 'dm:1', 'mid:2', 'am:1', 'fwd:2']),
  ..._variants('4-2-2-2', '4-2-2-2', '4-2-2-2', ['def:4', 'dm:2', 'am:2', 'fwd:2']),
  ..._variants('4-2-4', '4-2-4', '4-2-4', ['def:4', 'dm:2', 'fwd:4']),
  ..._variants('4-5-1', '4-5-1', '4-5-1', ['def:4', 'mid:5', 'fwd:1']),
  ..._variants('3-5-2', '3-5-2', '3-5-2', ['def:3', 'mid:5', 'fwd:2']),
  ..._variants('3-4-3', '3-4-3', '3-4-3', ['def:3', 'mid:4', 'fwd:3']),
  ..._variants('3-4-1-2', '3-4-1-2', '3-4-1-2', ['def:3', 'mid:4', 'am:1', 'fwd:2']),
  ..._variants('3-4-2-1', '3-4-2-1', '3-4-2-1', ['def:3', 'mid:4', 'am:2', 'fwd:1']),
  ..._variants('3-6-1', '3-6-1', '3-6-1', ['def:3', 'mid:6', 'fwd:1']),
  ..._variants('5-3-2', '5-3-2', '5-3-2', ['def:5', 'mid:3', 'fwd:2']),
  ..._variants('5-4-1', '5-4-1', '5-4-1', ['def:5', 'mid:4', 'fwd:1']),
  ..._variants('5-2-3', '5-2-3', '5-2-3', ['def:5', 'dm:2', 'fwd:3']),
  ..._variants('5-2-2-1', '5-2-2-1', '5-2-2-1', ['def:5', 'dm:2', 'am:2', 'fwd:1']),
  ..._variants('3-2-4-1', '3-2-4-1', '3-2-4-1', ['def:3', 'dm:2', 'am:4', 'fwd:1']),
  ..._variants('3-3-3-1', '3-3-3-1', '3-3-3-1', ['def:3', 'mid:3', 'am:3', 'fwd:1']),
  ..._variants('4-1-3-2', '4-1-3-2', '4-1-3-2', ['def:4', 'dm:1', 'mid:3', 'fwd:2']),
  ..._variants('4-2-1-3', '4-2-1-3', '4-2-1-3', ['def:4', 'dm:2', 'am:1', 'fwd:3']),
  ..._variants('5-3-1-1', '5-3-1-1', '5-3-1-1', ['def:5', 'mid:3', 'am:1', 'fwd:1']),
  ..._variants('6-3-1', '6-3-1', '6-3-1', ['def:6', 'mid:3', 'fwd:1']),
  ..._variants('3-2-5', '3-2-5', '3-2-5', ['def:3', 'dm:2', 'fwd:5']),
  ..._variants('3-3-4', '3-3-4', '3-3-4', ['def:3', 'mid:3', 'fwd:4']),
  ..._variants('3-3-2-2', '3-3-2-2', '3-3-2-2', ['def:3', 'mid:3', 'am:2', 'fwd:2']),
];

int _countIn(List<String> kinds, String base) {
  for (final k in kinds) {
    if (k.split(':').first == base) return int.parse(k.split(':').last);
  }
  return 0;
}

List<String> _shiftIn(List<String> kinds, String from, String to, int n) {
  final out = <String>[];
  for (final k in kinds) {
    final base = k.split(':').first;
    var num = int.parse(k.split(':').last);
    if (base == from) num -= n;
    if (base == to) num += n;
    if (num > 0) out.add('$base:$num');
  }
  if (!out.any((k) => k.startsWith(to))) out.add('$to:$n');
  const order = ['def', 'dm', 'mid', 'am', 'fwd'];
  out.sort((a, b) => order
      .indexOf(a.split(':').first)
      .compareTo(order.indexOf(b.split(':').first)));
  return out;
}

/// One shape, up to three versions of its midfield: with a holding midfielder,
/// with an attacking one, and with two holding. The screen names them in
/// Arabic only — «4-3-3 (وسط مهاجم)» — and the code stays internal.
List<Formation> _variants(
    String code, String nameAr, String nameEn, List<String> rawKinds) {
  var kinds = rawKinds;
  var baseName = nameAr;
  var baseNameEn = nameEn;
  // A three-man midfield is a pivot and two in front of him — never three men
  // doing the same job (محمد، ٢٨ ديسمبر ٢٠٢٦: «إنت عاملة التلاتة كلهم وسط بس»).
  var pivoted = false;
  if (_countIn(kinds, 'mid') == 3 && _countIn(kinds, 'dm') == 0) {
    kinds = _shiftIn(kinds, 'mid', 'dm', 1);
    pivoted = true;
  }
  final out = <Formation>[_build(code, baseName, baseNameEn, kinds)];
  int count(String base) => _countIn(kinds, base);

  List<String> shift(String from, String to, int n) =>
      _shiftIn(kinds, from, to, n);

  final mids = count('mid');
  if (mids >= 2 && count('dm') < 3 && !pivoted) {
    out.add(_build('$code|dm', '$nameAr (ارتكاز)', '$nameEn (DM)',
        shift('mid', 'dm', 1)));
  }
  if (mids >= 2 && count('am') < 4) {
    out.add(_build('$code|am', '$nameAr (وسط مهاجم)', '$nameEn (AM)',
        shift('mid', 'am', 1)));
  }
  if (pivoted && count('mid') >= 2 && count('dm') < 3) {
    out.add(_build('$code|dm2', '$nameAr (ارتكازين)', '$nameEn (double DM)',
        shift('mid', 'dm', 1)));
  }
  if (mids >= 3 && count('dm') < 3) {
    out.add(_build('$code|dm2', '$nameAr (ارتكازين)', '$nameEn (double DM)',
        shift('mid', 'dm', 2)));
  }
  // A shape with a thin midfield still has two versions: one holding player
  // pushed forward, or one of the advanced ones dropped back.
  // The code says what the version is: dm is the holding one, am the
  // attacking one, dm2 two holding men. The name and the line lean both read
  // the code, so a version can never say one thing and play another.
  if (mids < 2 && count('dm') >= 1 && count('am') < 4) {
    out.add(_build('$code|am', '$nameAr (وسط مهاجم)', '$nameEn (AM)',
        shift('dm', 'am', 1)));
  }
  if (mids < 2 && count('am') >= 1 && count('dm') < 2) {
    out.add(_build('$code|dm', '$nameAr (ارتكاز)', '$nameEn (DM)',
        shift('am', 'dm', 1)));
  }
  return out;
}


/// The Arabic name of a shape's midfield version, read from its own code.
String versionArOf(String code) {
  final p = code.split('|');
  if (p.length < 2) return '';
  return switch (p[1]) {
    'dm' => 'ارتكاز',
    'dm2' => 'ارتكازين',
    'am' => 'وسط مهاجم',
    _ => '',
  };
}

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
