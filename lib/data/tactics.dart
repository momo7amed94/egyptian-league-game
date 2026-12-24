/// OSM-style tactics model, tuned to Egyptian league football.
///
/// Everything here is data: the tactics screen renders it and the match engine
/// reads it. Names are Egyptian Arabic, not translated standard Arabic.
library;

class GamePlan {
  final String id;
  final String ar;
  final String en;
  final String descAr;
  final List<String> goodFormations;
  const GamePlan(this.id, this.ar, this.en, this.descAr, this.goodFormations);
}

const List<GamePlan> gamePlans = [
  // The five plans and the shapes each one suits, exactly as the rules
  // document's table «خطة اللعب ← التشكيلات المناسبة» lists them.
  GamePlan('wings', 'لعب على الأجنحة', 'Wing play',
      'الكورة على الأطراف والكرات العرضية.', ['4-3-3', '3-4-3', '4-4-2']),
  GamePlan('passing', 'لعب التمرير', 'Passing game',
      'استحواذ وتداول في الوسط.', ['4-4-2', '3-5-2', '3-3-2-2', '4-3-3']),
  GamePlan('shoot', 'تسديد من بعيد', 'Shoot on sight',
      'ارمي على المرمى من أي فرصة، ووسط مزدحم.', ['4-5-1', '4-2-3-1', '5-4-1']),
  GamePlan('counter', 'الهجمات المرتدة', 'Counter attack',
      'استحمل واخرج بمرتدة سريعة.',
      ['5-4-1', '5-3-2', '5-3-1-1', '5-2-3', '6-3-1']),
  GamePlan('longball', 'الكرات الطويلة', 'Long ball',
      'تعدّي الوسط بكرة طويلة للمهاجمين.', ['4-2-4', '5-2-3', '3-3-4', '3-2-5']),
];

GamePlan gamePlanFor(String id) =>
    gamePlans.firstWhere((p) => p.id == id, orElse: () => gamePlans[1]);

class LineTactic {
  final String id;
  final String ar;
  final String en;
  const LineTactic(this.id, this.ar, this.en);
}

const List<LineTactic> attackTactics = [
  LineTactic('attack_only', 'اهجم بس', 'Attack only'),
  LineTactic('support_mid', 'ساند الوسط', 'Support midfield'),
  LineTactic('drop_deep', 'ارجع لورا', 'Drop deep'),
];

const List<LineTactic> midfieldTactics = [
  LineTactic('stay', 'اقعد في مكانك', 'Stay in position'),
  LineTactic('push', 'اتقدم', 'Push forward'),
  LineTactic('protect', 'احمي الدفاع', 'Protect defence'),
];

const List<LineTactic> defenceTactics = [
  LineTactic('defend_deep', 'دافع لورا', 'Defend deep'),
  LineTactic('attacking_fb', 'ظهير هجومي', 'Attacking full-backs'),
  LineTactic('support_mid', 'ساند الوسط', 'Support midfield'),
];

class Tackling {
  final String id;
  final String ar;
  final String en;
  const Tackling(this.id, this.ar, this.en);
}

const List<Tackling> tacklingLevels = [
  Tackling('careful', 'حذر', 'Careful'),
  Tackling('normal', 'عادي', 'Normal'),
  Tackling('aggressive', 'عدواني', 'Aggressive'),
  Tackling('reckless', 'متهور', 'Reckless'),
];

/// Referee colours, least to most strict, with the highest safe tackle level.
class RefereeColour {
  final String id;
  final String ar;
  final String hex;
  final int maxTackle; // index into tacklingLevels
  const RefereeColour(this.id, this.ar, this.hex, this.maxTackle);
}

const List<RefereeColour> refereeColours = [
  RefereeColour('green', 'أخضر', '0xFF4FD08A', 3),
  RefereeColour('blue', 'أزرق', '0xFF4A90E2', 2),
  RefereeColour('yellow', 'أصفر', '0xFFE8C34A', 2),
  RefereeColour('orange', 'برتقالي', '0xFFE08A3C', 1),
  RefereeColour('red', 'أحمر', '0xFFE0685A', 0),
];

/// Slider words by band, 0-100.
String sliderWord(int v) {
  if (v <= 20) return 'دفاعي جدًا';
  if (v <= 40) return 'دفاعي';
  if (v <= 60) return 'متوازن';
  if (v <= 80) return 'هجومي';
  return 'هجومي جدًا';
}

/// Formation shapes for the OSM set. Each entry is the line kinds used by the
/// pitch builder in formations.dart.
const Map<String, List<String>> osmFormations = {
  '6-3-1': ['def:6', 'mid:3', 'fwd:1'],
  '5-4-1': ['def:5', 'mid:4', 'fwd:1'],
  '5-3-1-1': ['def:5', 'mid:3', 'am:1', 'fwd:1'],
  '5-3-2': ['def:5', 'mid:3', 'fwd:2'],
  '5-2-3': ['def:5', 'dm:2', 'fwd:3'],
  '4-5-1': ['def:4', 'mid:5', 'fwd:1'],
  '4-4-2': ['def:4', 'mid:4', 'fwd:2'],
  '3-5-2': ['def:3', 'mid:5', 'fwd:2'],
  '4-2-3-1': ['def:4', 'dm:2', 'am:3', 'fwd:1'],
  '3-3-2-2': ['def:3', 'mid:3', 'am:2', 'fwd:2'],
  '4-3-3': ['def:4', 'mid:3', 'fwd:3'],
  '3-4-3': ['def:3', 'mid:4', 'fwd:3'],
  '4-2-4': ['def:4', 'dm:2', 'fwd:4'],
  '3-2-5': ['def:3', 'dm:2', 'fwd:5'],
  '3-3-4': ['def:3', 'mid:3', 'fwd:4'],
  '3-2-3-2': ['def:3', 'dm:2', 'am:3', 'fwd:2'],
};

/// Egyptian football flavour used by the engine and the copy.
class EgyptianFlavour {
  /// Clubs that start with more money and a stronger squad.
  static const List<int> bigClubs = [7, 664, 44664]; // Ahly, Zamalek, Pyramids

  /// Home gates roughly by club following.
  static int expectedGate(int clubRating) => 20000 + clubRating * 620;

  /// Derby pairs get a louder, tighter atmosphere.
  static bool isDerby(int a, int b) {
    const pairs = {
      '7-664', '664-7', // Ahly vs Zamalek
    };
    return pairs.contains('$a-$b');
  }
}
