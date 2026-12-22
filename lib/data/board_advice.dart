/// What the president says before the next match.
///
/// Every line is one fact from the game, said in a sentence. There is no
/// advice without a cause: a healthy squad gets no line about injuries, and a
/// club with money gets no line about money. Nothing here is invented, and no
/// number appears that the game does not already hold.

class BoardAdvice {
  /// fixture | squad | money | fitness | table
  final String kind;
  final String textAr;
  final String textEn;
  const BoardAdvice({
    required this.kind,
    required this.textAr,
    required this.textEn,
  });
}

class BoardInput {
  /// The next match, when the fixture list already has one for this club.
  final int? nextRound;
  final String? opponentAr;
  final String? opponentEn;
  final bool? atHome;
  final int? opponentPosition;

  /// The eleven and the squad around them.
  final int starters;
  final int squadSize;
  final List<String> shortPositions;

  final int availableMoney;
  final int reservedMoney;
  final int injured;
  final int suspended;

  /// The tiredest man in the squad, 0..100, and whether the camp is running.
  final int? lowestFitness;
  final bool campActive;

  final int position;
  final int clubsInLeague;
  final int points;

  const BoardInput({
    this.nextRound,
    this.opponentAr,
    this.opponentEn,
    this.atHome,
    this.opponentPosition,
    this.starters = 0,
    this.squadSize = 0,
    this.shortPositions = const [],
    this.availableMoney = 0,
    this.reservedMoney = 0,
    this.injured = 0,
    this.suspended = 0,
    this.lowestFitness,
    this.campActive = false,
    this.position = 0,
    this.clubsInLeague = 0,
    this.points = 0,
  });
}

String _money(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return v < 0 ? '-$b' : '$b';
}

String _positionAr(int n) => '$n';
String _positionEn(int n) => '$n';

List<BoardAdvice> boardAdvice(BoardInput input) {
  final out = <BoardAdvice>[];

  if (input.nextRound != null &&
      input.opponentAr != null &&
      input.opponentEn != null) {
    final where = input.atHome == true
        ? ('على ملعبنا', 'at home')
        : ('برّه عندهم', 'away');
    final rank = input.opponentPosition;
    out.add(
      BoardAdvice(
        kind: 'fixture',
        textAr: 'الجولة ${input.nextRound}: ${input.opponentAr} '
            '${where.$1}${rank == null ? '' : '، وفي المركز ${_positionAr(rank)}'}',
        textEn: 'Round ${input.nextRound}: ${input.opponentEn} '
            '${where.$2}${rank == null ? '' : ', ${_positionEn(rank)} in the table'}',
      ),
    );
  }

  if (input.shortPositions.isNotEmpty) {
    final list = input.shortPositions.join(' و');
    out.add(
      BoardAdvice(
        kind: 'squad',
        textAr: 'ناقص عندنا في $list — التشكيلة فيها ${input.starters} لاعب',
        textEn: 'We are short in $list — the eleven has ${input.starters}',
      ),
    );
  } else if (input.starters < 11) {
    out.add(
      BoardAdvice(
        kind: 'squad',
        textAr: 'التشكيلة فيها ${input.starters} لاعب من 11',
        textEn: 'The eleven has ${input.starters} of 11',
      ),
    );
  }

  if (input.injured > 0 || input.suspended > 0) {
    final partsAr = <String>[];
    final partsEn = <String>[];
    if (input.injured > 0) {
      partsAr.add('${input.injured} مصاب');
      partsEn.add('${input.injured} injured');
    }
    if (input.suspended > 0) {
      partsAr.add('${input.suspended} موقوف');
      partsEn.add('${input.suspended} suspended');
    }
    out.add(
      BoardAdvice(
        kind: 'fitness',
        textAr: partsAr.join(' و'),
        textEn: partsEn.join(' and '),
      ),
    );
  }

  if (input.reservedMoney > 0) {
    out.add(
      BoardAdvice(
        kind: 'money',
        textAr: 'المتاح ${_money(input.availableMoney)} جنيه، '
            'ومحجوز ${_money(input.reservedMoney)} في عروض مفتوحة',
        textEn: '${_money(input.availableMoney)} EGP free, '
            '${_money(input.reservedMoney)} held in open offers',
      ),
    );
  }

  if (input.campActive) {
    out.add(
      const BoardAdvice(
        kind: 'fitness',
        textAr: 'المعسكر شغال، واللاعبين في إجازة من التدريب',
        textEn: 'The camp is running, the squad is off training',
      ),
    );
  } else if (input.lowestFitness != null && input.lowestFitness! < 60) {
    // The number is the man's own fitness, not a line we chose: it is only
    // said when there is somebody tired enough for it to mean something.
    out.add(
      BoardAdvice(
        kind: 'fitness',
        textAr: 'أقل لاعب عندنا لياقته ${input.lowestFitness} من 100',
        textEn: 'Our tiredest man is on ${input.lowestFitness} of 100',
      ),
    );
  }

  if (input.position > 0 && input.clubsInLeague > 0) {
    out.add(
      BoardAdvice(
        kind: 'table',
        textAr: 'إحنا في المركز ${input.position} من ${input.clubsInLeague} '
            'بـ${input.points} نقطة',
        textEn: 'We sit ${input.position} of ${input.clubsInLeague} '
            'on ${input.points} points',
      ),
    );
  }

  return out;
}
