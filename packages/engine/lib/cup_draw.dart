import 'dart:math';

class CupDraw {
  final List<(int, int)> ties;
  final List<int> byes;
  const CupDraw(this.ties, this.byes);
}

/// Only known entrants enter the draw. Normalize their order so the same
/// season and round draws the same fixtures on the server and every device.
CupDraw drawCupRound(
  Iterable<int> entrants, {
  required int seasonSeed,
  required int round,
}) {
  final ids = entrants.toSet().toList()..sort();
  if (ids.length < 2) return CupDraw(const [], List.unmodifiable(ids));
  // The next whole bracket: 21 clubs give five ties and eleven byes, so
  // sixteen clubs go through and every later round is complete.
  var bracket = 2;
  while (bracket < ids.length) {
    bracket *= 2;
  }
  ids.shuffle(Random((seasonSeed + 104729 * (round + 1)) & 0x7fffffff));
  final byeCount = bracket - ids.length;
  final byes = ids.take(byeCount).toList();
  final ties = <(int, int)>[
    for (var i = byeCount; i < ids.length; i += 2) (ids[i], ids[i + 1]),
  ];
  return CupDraw(List.unmodifiable(ties), List.unmodifiable(byes));
}

/// قرعة الدور التمهيدي للكأس (قرار ٢٢ ديسمبر ٢٠٢٦، وامتداده على ٢٠ فريق):
/// البطولة بتتوسّع لأقرب باكيت كامل (٣٢)، فالباقي بعدد الأندية بيتأهل مباشرة
/// وأقل الفرق ترتيبًا بتلعب الدور التمهيدي: الأعلى مع الأدنى (١٢×٢١ في حالة
/// ٢١ فريق، و١٣×٢٠ في حالة ٢٠ فريق)، فدور الـ١٦ بيبقى ١٦ فريق بالظبط.
/// [rankedIds] لازم تكون مرتبة بالترتيب: الأول هو صاحب المركز ١.
CupDraw drawCupOpeningRound(List<int> rankedIds) {
  final n = rankedIds.length;
  if (n < 2) return CupDraw(const [], List.unmodifiable(rankedIds));
  var bracket = 2;
  while (bracket < n) {
    bracket *= 2;
  }
  final byeCount = bracket - n;
  final tiesCount = (n - byeCount) ~/ 2;
  if (tiesCount <= 0) {
    return drawCupRound(rankedIds, seasonSeed: 0, round: 0);
  }
  final byes = rankedIds.take(byeCount).toList();
  final ties = <(int, int)>[];
  for (var i = 0; i < tiesCount; i++) {
    ties.add((rankedIds[byeCount + i], rankedIds[n - 1 - i]));
  }
  return CupDraw(List.unmodifiable(ties), List.unmodifiable(byes));
}
