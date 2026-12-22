/// البورد (أهداف الإدارة) — بند ٢٧ من فروق اللعبة عن OSM.
/// الإدارة بتحدد أهداف للموسم، وتقييمها ليك بيتحسب من اللي أنجزته.
library;

class BoardObjective {
  final String id;
  final String titleAr;
  final String titleEn;
  final int target;
  final int value;
  const BoardObjective({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.target,
    required this.value,
  });

  bool get done => value >= target;
  double get progress => target <= 0 ? 0 : (value / target).clamp(0.0, 1.0);
}

enum BoardMood { delighted, pleased, calm, worried, angry }

class BoardReport {
  final List<BoardObjective> objectives;
  final int score; // 0..100
  final BoardMood mood;
  const BoardReport(this.objectives, this.score, this.mood);

  int get met => objectives.where((o) => o.done).length;
}

/// تقييم البورد من أرقام الموسم. الأرقام اختيارنا (مش من محمد ولا من OSM):
/// المركز المطلوب، ودور الكأس المطلوب، والرصيد مش بالسالب.
BoardReport boardReport({
  required int rank, // ١ = الأول، ٠ = مش معروف
  required int points,
  required int roundsPlayed,
  required int cupRound, // ٠ = خرج، ١..٤ أدوار، ٤ = النهائي/البطل
  required int budget,
}) {
  final rankTarget = roundsPlayed <= 5 ? 10 : 6;
  final objectives = <BoardObjective>[
    BoardObjective(
      id: 'rank',
      titleAr: 'خليك في الـ$rankTarget الأوائل',
      titleEn: 'Finish in the top $rankTarget',
      target: 1,
      value: rank > 0 && rank <= rankTarget ? 1 : 0,
    ),
    BoardObjective(
      id: 'cup',
      titleAr: 'وصل لدور الـ٨ في الكأس',
      titleEn: 'Reach the cup quarter-final',
      target: 1,
      value: cupRound >= 2 ? 1 : 0,
    ),
    BoardObjective(
      id: 'money',
      titleAr: 'الخزنة مش بالسالب',
      titleEn: 'Stay out of debt',
      target: 1,
      value: budget >= 0 ? 1 : 0,
    ),
    BoardObjective(
      id: 'points',
      titleAr: 'اجمع ٢٠ نقطة',
      titleEn: 'Collect 20 points',
      target: 20,
      value: points,
    ),
  ];
  final met = objectives.where((o) => o.done).length;
  final score = (met * 100 / objectives.length).round();
  final mood = switch (score) {
    >= 100 => BoardMood.delighted,
    >= 75 => BoardMood.pleased,
    >= 50 => BoardMood.calm,
    >= 25 => BoardMood.worried,
    _ => BoardMood.angry,
  };
  return BoardReport(objectives, score, mood);
}
