/// The league paper.
///
/// Every line here is built from numbers the season already produced: the
/// round that was played, the table, the scorers, the passers, the runs and
/// the deals. Nothing is invented, and a line only appears when the fact
/// behind it exists — no filler to fill a page.

class NewsItem {
  /// round | result | table | scorers | assists | run | transfer | cup
  final String kind;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  const NewsItem({
    required this.kind,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
  });
}

class NewsScore {
  final int homeId;
  final int awayId;
  final int homeGoals;
  final int awayGoals;
  const NewsScore({
    required this.homeId,
    required this.awayId,
    required this.homeGoals,
    required this.awayGoals,
  });
}

class NewsRow {
  final int clubId;
  final int points;
  final int played;
  const NewsRow({
    required this.clubId,
    required this.points,
    required this.played,
  });
}

class NewsPlayer {
  final String nameAr;
  final String nameEn;
  final int value;
  const NewsPlayer({
    required this.nameAr,
    required this.nameEn,
    required this.value,
  });
}

class NewsDeal {
  final String playerAr;
  final String playerEn;
  final int amount;
  final String fromAr;
  final String fromEn;
  final String toAr;
  final String toEn;
  const NewsDeal({
    required this.playerAr,
    required this.playerEn,
    required this.amount,
    required this.fromAr,
    required this.fromEn,
    required this.toAr,
    required this.toEn,
  });
}

String _egp(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// [round] is the last round that was played, and [scores] are its matches.
List<NewsItem> leagueNewsFrom({
  required int? round,
  required List<NewsScore> scores,
  required List<NewsRow> table,
  required List<NewsPlayer> scorers,
  required List<NewsPlayer> assists,
  required List<NewsPlayer> runOfGoals,
  required int cleanSheetRun,
  required List<NewsDeal> deals,
  required String Function(int clubId, bool arabic) clubName,
  int? cupRound,
  int? cupChampionId,
}) {
  final out = <NewsItem>[];

  if (round != null && scores.isNotEmpty) {
    final goals = scores.fold<int>(0, (a, m) => a + m.homeGoals + m.awayGoals);
    NewsScore? big;
    for (final m in scores) {
      final gap = (m.homeGoals - m.awayGoals).abs();
      final best = big == null ? -1 : (big.homeGoals - big.awayGoals).abs();
      if (gap > best) big = m;
    }
    final home = big == null ? '' : clubName(big.homeId, true);
    final away = big == null ? '' : clubName(big.awayId, true);
    final homeEn = big == null ? '' : clubName(big.homeId, false);
    final awayEn = big == null ? '' : clubName(big.awayId, false);
    out.add(
      NewsItem(
        kind: 'round',
        titleAr: 'الجولة $round خلصت',
        titleEn: 'Round $round is done',
        bodyAr:
            '${scores.length} ماتشات و$goals هدف. أكبر نتيجة: $home '
            '${big?.homeGoals ?? 0}-${big?.awayGoals ?? 0} $away',
        bodyEn:
            '${scores.length} matches and $goals goals. Biggest score: $homeEn '
            '${big?.homeGoals ?? 0}-${big?.awayGoals ?? 0} $awayEn',
      ),
    );
  }

  if (table.length >= 2) {
    final leader = table.first;
    final second = table[1];
    final gap = leader.points - second.points;
    out.add(
      NewsItem(
        kind: 'table',
        titleAr: '${clubName(leader.clubId, true)} في القمة',
        titleEn: '${clubName(leader.clubId, false)} lead the table',
        bodyAr: gap == 0
            ? '${leader.points} نقطة بعد ${leader.played} ماتش، ومتساوي مع '
                '${clubName(second.clubId, true)}'
            : '${leader.points} نقطة بعد ${leader.played} ماتش، وفارق $gap '
                'عن ${clubName(second.clubId, true)}',
        bodyEn: gap == 0
            ? '${leader.points} points from ${leader.played}, level with '
                '${clubName(second.clubId, false)}'
            : '${leader.points} points from ${leader.played}, $gap clear of '
                '${clubName(second.clubId, false)}',
      ),
    );
  }

  if (scorers.isNotEmpty && scorers.first.value > 0) {
    final top = scorers.first;
    final next = scorers.length > 1 ? scorers[1].value : 0;
    out.add(
      NewsItem(
        kind: 'scorers',
        titleAr: '${top.nameAr} على قمة الهدافين',
        titleEn: '${top.nameEn} leads the scorers',
        bodyAr: '${top.value} هدف، وأقرب واحد وراه $next',
        bodyEn: '${top.value} goals, the next man on $next',
      ),
    );
  }

  if (assists.isNotEmpty && assists.first.value > 0) {
    final top = assists.first;
    out.add(
      NewsItem(
        kind: 'assists',
        titleAr: '${top.nameAr} أفضل ممرر',
        titleEn: '${top.nameEn} leads the assists',
        bodyAr: '${top.value} تمريرة حاسمة',
        bodyEn: '${top.value} assists',
      ),
    );
  }

  if (runOfGoals.isNotEmpty && runOfGoals.first.value > 1) {
    final top = runOfGoals.first;
    out.add(
      NewsItem(
        kind: 'run',
        titleAr: '${top.nameAr} بيسجل كل ماتش',
        titleEn: '${top.nameEn} cannot stop scoring',
        bodyAr: '${top.value} ماتشات ورا بعض بهدف على الأقل',
        bodyEn: '${top.value} matches in a row with a goal',
      ),
    );
  }

  if (cleanSheetRun > 1) {
    out.add(
      NewsItem(
        kind: 'run',
        titleAr: 'شبكة نضيفة',
        titleEn: 'Nothing past the keeper',
        bodyAr: '$cleanSheetRun ماتشات ورا بعض من غير هدف',
        bodyEn: '$cleanSheetRun matches in a row without conceding',
      ),
    );
  }

  for (final d in deals.take(3)) {
    out.add(
      NewsItem(
        kind: 'transfer',
        titleAr: '${d.playerAr} إلى ${d.toAr}',
        titleEn: '${d.playerEn} to ${d.toEn}',
        bodyAr: 'من ${d.fromAr} مقابل ${_egp(d.amount)} جنيه',
        bodyEn: 'from ${d.fromEn} for ${_egp(d.amount)} EGP',
      ),
    );
  }

  if (cupChampionId != null) {
    out.add(
      NewsItem(
        kind: 'cup',
        titleAr: 'كأس مصر خلصت',
        titleEn: 'The cup is over',
        bodyAr: '${clubName(cupChampionId, true)} خدت البطولة',
        bodyEn: '${clubName(cupChampionId, false)} lifted it',
      ),
    );
  } else if (cupRound != null && cupRound > 0) {
    // A round number only means something once the cup has actually started:
    // round zero is "not yet", and the paper does not print a zero.
    out.add(
      NewsItem(
        kind: 'cup',
        titleAr: 'كأس مصر',
        titleEn: 'The cup',
        bodyAr: 'الدور الحالي: $cupRound',
        bodyEn: 'Current round: $cupRound',
      ),
    );
  }

  return out;
}
