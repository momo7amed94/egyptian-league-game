/// The market's foreign faces, worked out on the server so every phone sees
/// the same list at the same price.
library;

import 'dart:math';

/// One generated signing.
class MarketPlayer {
  const MarketPlayer({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.nationality,
    required this.group,
    required this.positionAr,
    required this.position,
    required this.age,
    required this.rating,
    required this.value,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String nationality;
  final String group;
  final String positionAr;
  final String position;
  final int age;
  final int rating;
  final int value;

  Map<String, Object> toJson() => {
    'id': id,
    'name_ar': nameAr,
    'name_en': nameEn,
    'nationality': nationality,
    'group': group,
    'position_ar': positionAr,
    'position': position,
    'age': age,
    'rating': rating,
    'value': value,
  };

  factory MarketPlayer.fromJson(Map<String, dynamic> j) => MarketPlayer(
    id: j['id'] as String,
    nameAr: j['name_ar'] as String? ?? '',
    nameEn: j['name_en'] as String? ?? '',
    nationality: j['nationality'] as String? ?? '',
    group: j['group'] as String? ?? 'MID',
    positionAr: j['position_ar'] as String? ?? '',
    position: j['position'] as String? ?? '',
    age: (j['age'] as num?)?.toInt() ?? 26,
    rating: (j['rating'] as num?)?.toInt() ?? 60,
    value: (j['value'] as num?)?.toInt() ?? 0,
  );
}

/// What the league already pays for a line at a rating, so a generated face is
/// priced inside the market instead of above it.
int comparableValue({
  required String group,
  required int rating,
  required List<({String group, int rating, int value})> squad,
}) {
  final vals = <int>[];
  for (final p in squad) {
    if (p.group != group) continue;
    if ((p.rating - rating).abs() > 3) continue;
    if (p.value > 0) vals.add(p.value);
  }
  if (vals.isEmpty) return 0;
  vals.sort();
  return vals[vals.length ~/ 2];
}

/// The club's price for a player, the same sum the phone uses.
int marketValue({required int rating, required int age, required String group}) {
  final r = rating.clamp(30, 99).toDouble();
  final ageFactor = (1 - (age - 24) * 0.022).clamp(0.55, 1.25);
  final posFactor = switch (group) {
    'FWD' => 1.10,
    'MID' => 1.00,
    'DEF' => 0.95,
    _ => 0.88,
  };
  final v = 0.0094 * pow(r, 4.4) * ageFactor * posFactor;
  return (v / 10000).round() * 10000;
}

const List<(String, String, String)> foreignPool = [
  ('ميلوش بتروفيتش', 'Milos Petrovic', 'صربي'),
  ('أمادو ديالو', 'Amadou Diallo', 'سنغالي'),
  ('يوسف بن علي', 'Youssef Ben Ali', 'مغربي'),
  ('كريم السعيدي', 'Karim Saidi', 'تونسي'),
  ('دييغو كاردوزو', 'Diego Cardozo', 'أوروغوياني'),
  ('جون مينساه', 'John Mensah', 'غاني'),
  ('لوكاس فييرا', 'Lucas Vieira', 'برازيلي'),
  ('أنطونيو ريفاس', 'Antonio Rivas', 'كولومبي'),
];

const Map<String, (String, String)> foreignPos = {
  'GK': ('حارس مرمى', 'GK'),
  'DEF': ('مدافع', 'CB'),
  'MID': ('وسط', 'CM'),
  'FWD': ('مهاجم', 'ST'),
};

/// Two new faces from abroad, decided by the round's own seed.
List<MarketPlayer> marketWave({
  required int round,
  required int sequenceStart,
  required int count,
  required List<({String group, int rating, int value})> squad,
}) {
  final r = Random(round * 7919 + 13);
  const groups = ['GK', 'DEF', 'MID', 'FWD'];
  final out = <MarketPlayer>[];
  for (var i = 0; i < count; i++) {
    final pick = foreignPool[r.nextInt(foreignPool.length)];
    final group = groups[r.nextInt(groups.length)];
    final pos = foreignPos[group]!;
    final rating = 62 + r.nextInt(16);
    final ref = comparableValue(group: group, rating: rating, squad: squad);
    var age = 20 + r.nextInt(12);
    if (ref > 0) {
      final posFactor = switch (group) {
        'FWD' => 1.10,
        'MID' => 1.00,
        'DEF' => 0.95,
        _ => 0.88,
      };
      final raw = 0.0094 * pow(rating.toDouble(), 4.4) * posFactor;
      if (raw > 0) {
        age = (24 + ((1 - ref / raw) / 0.022)).round().clamp(18, 34);
      }
    }
    final value = marketValue(rating: rating, age: age, group: group);
    if (value <= 0) continue;
    out.add(
      MarketPlayer(
        id: 'fr-${sequenceStart + i}',
        nameAr: pick.$1,
        nameEn: pick.$2,
        nationality: pick.$3,
        group: group,
        positionAr: pos.$1,
        position: pos.$2,
        age: age,
        rating: rating,
        value: value,
      ),
    );
  }
  return out;
}
