/// Missions and achievements: the season's goals and the money they pay.
///
/// Progress is derived from numbers the game already keeps (match results,
/// transfers, dev points spent, the cup run, the table position), so a mission
/// can never disagree with what the other screens show. Only the "claimed"
/// flag is stored.
library;

import 'economy.dart';
import 'engine.dart';

class MissionStats {
  final int played;
  final int wins;
  final int draws;
  final int losses;
  final int goalsFor;
  final int goalsAgainst;
  final int cleanSheets;
  final int bestUnbeaten;
  final int bought;
  final int sold;
  final int devSpent;
  final int cupRound;
  final int cupWon;
  final int superWon;
  final int rank;
  final int points;
  /// عدد الجولات المتصلة اللي الفريق قضاها على القمة (قرار ٢٢ ديسمبر).
  final int topStreak;

  const MissionStats({
    this.played = 0,
    this.wins = 0,
    this.draws = 0,
    this.losses = 0,
    this.goalsFor = 0,
    this.goalsAgainst = 0,
    this.cleanSheets = 0,
    this.bestUnbeaten = 0,
    this.bought = 0,
    this.sold = 0,
    this.devSpent = 0,
    this.cupRound = 0,
    this.cupWon = 0,
    this.superWon = 0,
    this.rank = 0,
    this.topStreak = 0,
    this.points = 0,
  });
}

enum MissionGroup { mission, achievement }

class MissionDef {
  final String id;
  final String titleAr;
  final String titleEn;
  final String descAr;
  final String descEn;
  final MissionGroup group;
  final int target;
  final int reward;
  final int Function(MissionStats) value;

  const MissionDef({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.descAr,
    required this.descEn,
    required this.group,
    required this.target,
    required this.reward,
    required this.value,
  });
}

class MissionView {
  final MissionDef def;
  final int raw;
  final bool claimed;

  const MissionView({
    required this.def,
    required this.raw,
    required this.claimed,
  });

  int get progress => raw < 0 ? 0 : (raw > def.target ? def.target : raw);
  bool get done => raw >= def.target;
  bool get claimable => done && !claimed;
  double get ratio => def.target == 0 ? 1 : (progress / def.target).clamp(0, 1);
}

int _cupWon(MissionStats s) => s.cupWon;
int _superWon(MissionStats s) => s.superWon;

/// Season missions, then the longer achievements. Ids are stored, so never
/// rename one that has shipped.
const List<MissionDef> missionDefs = [
  MissionDef(
    id: 'win1',
    titleAr: 'أول انتصار',
    titleEn: 'First win',
    descAr: 'اكسب ماتش واحد',
    descEn: 'Win one match',
    group: MissionGroup.mission,
    target: 1,
    reward: Economy.missionWin1,
    value: _wins,
  ),
  MissionDef(
    id: 'win3',
    titleAr: 'ثلاثية انتصارات',
    titleEn: 'Three wins',
    descAr: 'اكسب 3 ماتشات',
    descEn: 'Win 3 matches',
    group: MissionGroup.mission,
    target: 3,
    reward: Economy.missionWin3,
    value: _wins,
  ),
  MissionDef(
    id: 'clean3',
    titleAr: 'شباك نظيفة',
    titleEn: 'Clean sheets',
    descAr: '3 ماتشات من غير ما تستقبل هدف',
    descEn: 'Keep 3 clean sheets',
    group: MissionGroup.mission,
    target: 3,
    reward: Economy.missionClean3,
    value: _clean,
  ),
  MissionDef(
    id: 'goals10',
    titleAr: '10 أهداف',
    titleEn: '10 goals',
    descAr: 'سجل 10 أهداف في الموسم',
    descEn: 'Score 10 goals this season',
    group: MissionGroup.mission,
    target: 10,
    reward: Economy.missionGoals10,
    value: _goalsFor,
  ),
  MissionDef(
    id: 'unbeaten5',
    titleAr: '5 من غير خسارة',
    titleEn: '5 unbeaten',
    descAr: '5 ماتشات ورا بعض من غير خسارة',
    descEn: '5 matches in a row without losing',
    group: MissionGroup.mission,
    target: 5,
    reward: Economy.missionUnbeaten5,
    value: _unbeaten,
  ),
  MissionDef(
    id: 'top1',
    titleAr: 'قمة الجدول',
    titleEn: 'Top of the table',
    descAr: 'فضل على قمة الجدول ٣ جولات متصلة',
    descEn: 'Stay top for three rounds running',
    group: MissionGroup.mission,
    target: 3,
    reward: Economy.missionTop1,
    value: _top,
  ),
  MissionDef(
    id: 'buy1',
    titleAr: 'صفقة أولى',
    titleEn: 'First signing',
    descAr: 'اشتري لاعب من السوق',
    descEn: 'Buy a player from the market',
    group: MissionGroup.mission,
    target: 1,
    reward: Economy.missionBuy1,
    value: _bought,
  ),
  MissionDef(
    id: 'sell1',
    titleAr: 'بيعة',
    titleEn: 'First sale',
    descAr: 'بيع لاعب',
    descEn: 'Sell a player',
    group: MissionGroup.mission,
    target: 1,
    reward: Economy.missionSell1,
    value: _sold,
  ),
  MissionDef(
    id: 'dev5',
    titleAr: 'شغل على اللاعبين',
    titleEn: 'Player development',
    descAr: 'اصرف 5 نقاط تطوير',
    descEn: 'Spend 5 development points',
    group: MissionGroup.mission,
    target: 5,
    reward: Economy.missionDev5,
    value: _dev,
  ),
  MissionDef(
    id: 'cupqf',
    titleAr: 'ربع نهائي الكأس',
    titleEn: 'Cup quarter-final',
    descAr: 'وصل لدور الـ8 في كأس مصر',
    descEn: 'Reach the Egypt Cup quarter-final',
    group: MissionGroup.mission,
    target: 3,
    reward: Economy.missionCupQf,
    value: _cupRound,
  ),
  MissionDef(
    id: 'cupsf',
    titleAr: 'نص نهائي الكأس',
    titleEn: 'Cup semi-final',
    descAr: 'وصل لنص نهائي كأس مصر',
    descEn: 'Reach the Egypt Cup semi-final',
    group: MissionGroup.mission,
    target: 4,
    reward: Economy.missionCupSf,
    value: _cupRound,
  ),
  MissionDef(
    id: 'cupwin',
    titleAr: 'بطل الكأس',
    titleEn: 'Cup winner',
    descAr: 'اكسب كأس مصر',
    descEn: 'Win the Egypt Cup',
    group: MissionGroup.mission,
    target: 1,
    reward: Economy.missionCupWin,
    value: _cupWon,
  ),
  MissionDef(
    id: 'goals30',
    titleAr: 'آلة أهداف',
    titleEn: 'Goal machine',
    descAr: 'سجل 30 هدف في موسم واحد',
    descEn: 'Score 30 goals in one season',
    group: MissionGroup.achievement,
    target: 30,
    reward: Economy.missionGoals30,
    value: _goalsFor,
  ),
  MissionDef(
    id: 'wins10',
    titleAr: '10 انتصارات',
    titleEn: '10 wins',
    descAr: 'اكسب 10 ماتشات في موسم واحد',
    descEn: 'Win 10 matches in one season',
    group: MissionGroup.achievement,
    target: 10,
    reward: Economy.missionWins10,
    value: _wins,
  ),
  MissionDef(
    id: 'unbeaten10',
    titleAr: '10 من غير خسارة',
    titleEn: '10 unbeaten',
    descAr: '10 ماتشات ورا بعض من غير خسارة',
    descEn: '10 matches in a row without losing',
    group: MissionGroup.achievement,
    target: 10,
    reward: Economy.missionUnbeaten10,
    value: _unbeaten,
  ),
  MissionDef(
    id: 'superwin',
    titleAr: 'بطل السوبر',
    titleEn: 'Super cup winner',
    descAr: 'اكسب السوبر المصري',
    descEn: 'Win the Egyptian Super Cup',
    group: MissionGroup.achievement,
    target: 1,
    reward: Economy.missionSuperWin,
    value: _superWon,
  ),
];

int _wins(MissionStats s) => s.wins;
int _clean(MissionStats s) => s.cleanSheets;
int _goalsFor(MissionStats s) => s.goalsFor;
int _unbeaten(MissionStats s) => s.bestUnbeaten;
// First place only counts once a match has actually been played: at
// kick-off every club sits on zero points and the table order is arbitrary.
int _top(MissionStats s) => s.topStreak;
int _bought(MissionStats s) => s.bought;
int _sold(MissionStats s) => s.sold;
int _dev(MissionStats s) => s.devSpent;
int _cupRound(MissionStats s) => s.cupRound;

List<MissionView> buildMissionViews(
  MissionStats stats,
  Set<String> claimed,
) => [
  for (final d in missionDefs)
    MissionView(def: d, raw: d.value(stats), claimed: claimed.contains(d.id)),
];

/// How many rewards are waiting to be collected right now.
int claimableCount(List<MissionView> views) =>
    views.where((v) => v.claimable).length;

/// The whole purse already collected from missions.
int claimedTotal(List<MissionView> views) =>
    views.where((v) => v.claimed).fold(0, (sum, v) => sum + v.def.reward);

/// A club's season numbers, counted from the matches it played in order, so
/// the server can settle missions without asking a phone.
MissionStats seasonStats({
  required int clubId,
  required List<MatchResult> results,
  int rank = 0,
  int points = 0,
  int bought = 0,
  int sold = 0,
  int devSpent = 0,
  int cupRound = 0,
  int cupWon = 0,
  int superWon = 0,
}) {
  var played = 0, wins = 0, draws = 0, losses = 0;
  var gf = 0, ga = 0, clean = 0;
  var run = 0, best = 0;
  for (final m in results) {
    final atHome = m.homeId == clubId;
    if (!atHome && m.awayId != clubId) continue;
    final mine = atHome ? m.homeGoals : m.awayGoals;
    final theirs = atHome ? m.awayGoals : m.homeGoals;
    played++;
    gf += mine;
    ga += theirs;
    if (theirs == 0) clean++;
    if (mine > theirs) {
      wins++;
      run++;
    } else if (mine == theirs) {
      draws++;
      run++;
    } else {
      losses++;
      run = 0;
    }
    if (run > best) best = run;
  }
  return MissionStats(
    played: played,
    wins: wins,
    draws: draws,
    losses: losses,
    goalsFor: gf,
    goalsAgainst: ga,
    cleanSheets: clean,
    bestUnbeaten: best,
    bought: bought,
    sold: sold,
    devSpent: devSpent,
    cupRound: cupRound,
    cupWon: cupWon,
    superWon: superWon,
    rank: rank,
    points: points,
  );
}
