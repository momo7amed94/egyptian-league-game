import '../core/clock.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'notifications.dart';
import 'managers.dart';
import 'season_cloud.dart';
import 'scouting.dart';
import 'board.dart';
import 'news.dart';
import 'records.dart';
import 'league_chat.dart';
import 'board_advice.dart';
import 'dart:math';
import 'package:egypt_engine/engine.dart';
import 'package:egypt_engine/cup_draw.dart';
import 'package:egypt_engine/cup_day.dart';
import 'package:egypt_engine/economy.dart';
import 'package:egypt_engine/round_json.dart';
import 'package:egypt_engine/training_day.dart';
import 'package:egypt_engine/missions.dart';
import 'package:egypt_engine/round.dart';
import 'match_ledger.dart';
import 'legends.dart';
import 'formations.dart';
import 'tactics.dart';

export 'formations.dart';
import 'game_repository.dart';
import 'models.dart';
import 'repository.dart';

class UserSession {
  final String email;
  final String name;
  const UserSession({required this.email, required this.name});
}

class CupTie {
  final int round; // 0 R32 .. 3 SF (two legs), 4 Final (one match)
  final int homeId; // first-leg home side
  final int awayId;
  int? homeGoals; // aggregate for the first-leg home side
  int? awayGoals;
  int? penHome;
  int? penAway;
  int? etHome; // goals in the 30 extra minutes, home side of the tie
  int? etAway;
  // the two legs, from the point of view of the first-leg home side
  int? leg1For;
  int? leg1Against;
  int? leg2For;
  int? leg2Against;
  CupTie(this.round, this.homeId, this.awayId);

  // Every round before the final is home and away; the final is one match.
  bool get twoLegs => round < 4;

  bool get played => homeGoals != null && awayGoals != null;

  int? get winnerId {
    if (!played) return null;
    if (homeGoals! > awayGoals!) return homeId;
    if (awayGoals! > homeGoals!) return awayId;
    if (penHome != null && penAway != null) {
      return penHome! > penAway! ? homeId : awayId;
    }
    return null;
  }

  String encode() => [
    homeGoals ?? '',
    awayGoals ?? '',
    penHome ?? '',
    penAway ?? '',
    etHome ?? '',
    etAway ?? '',
    leg1For ?? '',
    leg1Against ?? '',
    leg2For ?? '',
    leg2Against ?? '',
  ].join('-');
}

/// حدث في سجل النادي.
class ClubEvent {
  final int season;
  final String day;
  // match | transfer | development | board | cup | training | injury |
  // standings | offer | manager
  final String kind;
  final String ar;
  final String en;
  const ClubEvent({
    required this.season,
    required this.day,
    required this.kind,
    required this.ar,
    required this.en,
  });

  Map<String, Object> toJson() => {
        'season': season,
        'day': day,
        'kind': kind,
        'ar': ar,
        'en': en,
      };

  static ClubEvent fromJson(Map<String, dynamic> j) => ClubEvent(
        season: (j['season'] as num?)?.toInt() ?? 0,
        day: '${j['day'] ?? ''}',
        kind: '${j['kind'] ?? ''}',
        ar: '${j['ar'] ?? ''}',
        en: '${j['en'] ?? ''}',
      );
}

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState I = AppState._();

  final LeagueRepository repo = FirestoreLeagueRepository();
  final LeagueRepository fallback = AssetLeagueRepository();

  bool arabic = true;
  bool firebaseReady = false;
  bool loadingLeague = false;
  String? loadError;

  LeagueData? league;
  UserSession? user;
  Club? club;

  final Map<String, String> lineup = {};
  String formationCode = '4-2-3-1';
  /// The plan is the style (محمد: «الخطة هي الأسلوب، التشكيل مختلف أصلًا»).
  String get styleId => plan;
  String tactic = 'balanced';
  String press = 'mid';

  // OSM-style tactics
  String plan = 'passing';
  int pressSlider = 50;
  int styleSlider = 50;
  int tempoSlider = 50;
  String lineAttack = 'attack_only';
  String lineMid = 'stay';
  String lineDef = 'defend_deep';
  String marking = 'zone';
  bool offsideTrap = false;
  String tackling = 'normal';

  // Specialists and nationality bonus
  final Map<String, String> specialists =
      {}; // captain|pens|fk|corners -> playerId

  static const List<List<String>> specialistRoles = [
    ['captain', 'الكابتن'],
    ['pens', 'ضربات الجزاء'],
    ['fk', 'الضربات الحرة'],
    ['corners', 'الركنيات'],
  ];

  Player? specialistPlayer(String role) {
    final id = specialists[role];
    if (id == null) return null;
    for (final p in startingXI) {
      if (p.id == id) return p;
    }
    return null;
  }

  void setSpecialist(String role, String playerId) {
    specialists[role] = playerId;
    notifyListeners();
    _persist();
  }

  /// Six or more players with the same nationality in the XI lift the side.
  int get sameNationCount {
    final counts = <String, int>{};
    for (final p in startingXI) {
      final n = p.nat;
      if (n == null || n.isEmpty) continue;
      counts[n] = (counts[n] ?? 0) + 1;
    }
    if (counts.isEmpty) return 0;
    return counts.values.reduce((a, b) => a > b ? a : b);
  }

  bool get nationalityBonus => sameNationCount >= 6;

  double get _specialistBonus {
    var b = 0.0;
    if (specialistPlayer('captain') != null) b += 0.2;
    if (specialistPlayer('pens') != null) b += 0.15;
    if (specialistPlayer('fk') != null) b += 0.25;
    if (specialistPlayer('corners') != null) b += 0.25;
    if (nationalityBonus) b += 0.8;
    return b;
  }

  // Cup and super cup
  static const int cupPrize = cupChampionPrize;

  /// Cup money for each round a club goes through, on top of the trophy.
  static const List<int> cupRoundRewards = cupAdvanceAwards;
  int lastCupRoundReward = 0;

  /// Cup money paid to this club over the season, so the finance screen can
  /// show where the money came from.
  int cupMoneyThisSeason = 0;

  /// The bonus paid at the end of a season for the title and for the board's
  /// target, so a season ends with something in the account.
  static const int leagueTitleBonus = Economy.leagueTitleBonus;
  static const int boardTargetBonus = Economy.boardTargetBonus;
  int lastSeasonBonus = 0;

  /// What a season pays at the end: the title bonus, and the board's target.
  static int seasonBonus({
    required int myId,
    required int championId,
    required int myPosition,
    required int target,
  }) {
    var b = 0;
    if (championId == myId) b += leagueTitleBonus;
    if (myPosition > 0 && myPosition <= target) b += boardTargetBonus;
    return b;
  }

  /// What one cup round pays a club that goes through. The final is at a
  /// neutral ground, so it also carries half the sponsor money for that match.
  static int cupReward(int round, {int sponsorHalf = 0}) {
    final base = round < cupRoundRewards.length ? cupRoundRewards[round] : 0;
    return base + (round == 4 ? sponsorHalf : 0);
  }

  bool cupPrizePaid = false;
  int lastCupPrize = 0;

  /// Deciding cup days whose server award receipt this club has banked.
  final Set<int> cupSettled = {};

  /// The days a cup tie is decided: the second leg of each round, then the
  /// final. Each carries the server's receipt for the winners and the money.
  static const List<int> cupSettlementRounds = [36, 38, 40, 42, 43];

  final List<CupTie> cupTies = [];
  int cupRound = 0;
  int? cupChampionId;
  int? superHomeId;
  int? superAwayId;
  int? superHomeGoals;
  int? superEtHome;
  int? superEtAway;
  int? superPenHome;
  int? superPenAway;
  int? superAwayGoals;
  int? superWinnerId;

  static const _cupRoundNames = [
    'الدور التمهيدي',
    'دور الـ16',
    'ربع النهائي',
    'نصف النهائي',
    'النهائي',
  ];

  String get cupRoundNameEn {
    const en = [
      'Preliminary round',
      'Round of 16',
      'Quarter-final',
      'Semi-final',
      'Final',
    ];
    return cupRound >= 0 && cupRound < en.length ? en[cupRound] : '';
  }

  String get currentCupRoundName =>
      cupRound >= 0 && cupRound < _cupRoundNames.length
      ? _cupRoundNames[cupRound]
      : '';

  String cupRoundName(int r) =>
      r >= 0 && r < _cupRoundNames.length ? _cupRoundNames[r] : '';

  bool get cupDone => cupChampionId != null;

  List<CupTie> tiesForRound(int r) =>
      cupTies.where((t) => t.round == r).toList();

  /// Twelve second-division clubs that only exist in the cup.
  static const List<String> _lowerNames = [
    'بني سويف',
    'المنصورة',
    'دمياط',
    'أسوان',
    'الألومنيوم',
    'شبين القناطر',
    'بلدية المحلة',
    'دكرنس',
    'أبو قير للأسمدة',
    'كفر الشيخ',
    'مكادي',
    'طنطا',
  ];

  final List<Club> cupExtras = [];

  void _buildCupExtras() {
    if (cupExtras.isNotEmpty) return;
    for (var i = 0; i < _lowerNames.length; i++) {
      final name = _lowerNames[i];
      cupExtras.add(
        Club(
          id: 9001 + i,
          ar: name,
          en: name,
          players: const [],
          rating: 46 + (i % 6),
        ),
      );
    }
  }

  /// Test hook: draws the cup again with the current season start.
  void rebuildCupForTest() => _buildCup();

  void _buildCup() {
    cupTies.clear();
    cupRound = 0;
    cupChampionId = null;
    cupPrizePaid = false;
    lastCupPrize = 0;
    lastCupRoundReward = 0;
    cupMoneyThisSeason = 0;
    superHomeId = null;
    superAwayId = null;
    superHomeGoals = null;
    superAwayGoals = null;
    superWinnerId = null;
    if (clubs.isEmpty) return;
    // قرعة الكأس: ٢١ فريق مرتبين بالتقييم، أول ١١ مباشرين وخمس مباريات
    // تمهيدية بين ١٢–٢١ (قرار ٢٢ ديسمبر ٢٠٢٦).
    final ranked = [...clubs]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final opening = drawCupOpeningRound([for (final c in ranked) c.id]);
    for (final (home, away) in opening.ties) {
      cupTies.add(CupTie(0, home, away));
    }
  }

  int get _cupSeasonSeed => seasonStart?.millisecondsSinceEpoch ?? seasonNumber;

  List<int> get openingCupByes {
    final opening = tiesForRound(0);
    if (opening.isEmpty || opening.length * 2 >= clubs.length) return const [];
    final played = {
      for (final t in opening) ...[t.homeId, t.awayId],
    };
    return [
      for (final c in clubs)
        if (!played.contains(c.id)) c.id,
    ];
  }

  /// Cup rounds land every four league rounds.
  void _syncCup() {
    while (cupRound < 5) {
      final due =
          cupRound < cupRoundDueDays.length ? cupRoundDueDays[cupRound] : cupFinalDay;
      if (seasonDay < due) break;
      if (!_simulateCupRound(cupRound)) break;
      cupRound++;
    }
    _syncSuperCup();
  }

  bool _simulateCupRound(int round) {
    final ties = tiesForRound(round);
    if (ties.isEmpty) return false;
    for (final t in ties) {
      if (t.played) continue;
      final hc = clubById(t.homeId);
      final ac = clubById(t.awayId);
      if (hc == null || ac == null) continue;
      final meId = club?.id;

      (int, int) playLeg(int leg) {
        final homeIsFirst = leg == 1;
        final home = homeIsFirst ? hc : ac;
        final away = homeIsFirst ? ac : hc;
        final isMine = meId != null && (home.id == meId || away.id == meId);
        final res = simulateMatch(
          refereeStrictness: refereeColours.indexOf(referee),
          home: setupFor(home, human: isMine && home.id == meId),
          away: setupFor(away, human: isMine && away.id == meId),
          round: 100 + round * 2 + leg,
          homeSquad: picksFor(home, human: isMine && home.id == meId),
          awaySquad: picksFor(away, human: isMine && away.id == meId),
        );
        // from the first-leg home side's point of view
        return homeIsFirst
            ? (res.homeGoals, res.awayGoals)
            : (res.awayGoals, res.homeGoals);
      }

      final first = playLeg(1);
      t.leg1For = first.$1;
      t.leg1Against = first.$2;
      var totalFor = first.$1;
      var totalAgainst = first.$2;

      if (t.twoLegs) {
        final second = playLeg(2);
        t.leg2For = second.$1;
        t.leg2Against = second.$2;
        totalFor += second.$1;
        totalAgainst += second.$2;
      }

      t.homeGoals = totalFor;
      t.awayGoals = totalAgainst;

      if (totalFor == totalAgainst) {
        // 30 minutes of extra time with tired legs, then a shootout decided by
        // the takers' ratings, the opposing keeper and squad morale.
        final homeIsFirst = true;
        final et = playExtraTime(
          home: setupFor(hc, human: meId != null && hc.id == meId),
          away: setupFor(ac, human: meId != null && ac.id == meId),
          round: 700 + round,
          homeFatigue: fatigueOf(hc, human: meId != null && hc.id == meId),
          awayFatigue: fatigueOf(ac, human: meId != null && ac.id == meId),
        );
        t.etHome = et.homeGoals;
        t.etAway = et.awayGoals;
        totalFor += et.homeGoals;
        totalAgainst += et.awayGoals;
        t.homeGoals = totalFor;
        t.awayGoals = totalAgainst;
        if (homeIsFirst && totalFor == totalAgainst) {
          final so = penaltyShootout(
            homeSquad: picksFor(hc, human: meId != null && hc.id == meId),
            awaySquad: picksFor(ac, human: meId != null && ac.id == meId),
            homeMorale: moraleOf11(hc, human: meId != null && hc.id == meId),
            awayMorale: moraleOf11(ac, human: meId != null && ac.id == meId),
            seed: matchSeed(900 + round, t.homeId, t.awayId),
          );
          t.penHome = so.homeScore;
          t.penAway = so.awayScore;
        }
      }
    }
    if (ties.any((t) => t.winnerId == null)) return false;
    if (round < 4) {
      // Money on every round a club goes through, and a final at a neutral
      // ground where only half the sponsor money for that match arrives.
      final meId2 = club?.id;
      if (meId2 != null) {
        final myTie = ties
            .where((t) => t.homeId == meId2 || t.awayId == meId2)
            .toList();
        if (myTie.isNotEmpty && myTie.first.winnerId == meId2) {
          lastCupRoundReward = cupReward(
            round,
            sponsorHalf: (sponsorIncome / 2).round(),
          );
          budget += lastCupRoundReward;
          cupMoneyThisSeason += lastCupRoundReward;
          logClubEvent(
            'cup',
            'الكأس: عدّيت دور $round بـ${_money(lastCupRoundReward)}',
            'Cup: through round $round with ${_money(lastCupRoundReward)}',
          );
        }
      }
      final winners = [
        ...ties.map((t) => t.winnerId!),
        if (round == 0) ...openingCupByes,
      ];
      if (tiesForRound(round + 1).isEmpty) {
        final next = drawCupRound(
          winners,
          seasonSeed: _cupSeasonSeed,
          round: round + 1,
        );
        for (final (home, away) in next.ties) {
          cupTies.add(CupTie(round + 1, home, away));
        }
      }
    } else {
      cupChampionId = ties.isNotEmpty ? ties.first.winnerId : null;
      if (cupChampionId != null && !cupPrizePaid) {
        cupPrizePaid = true;
        if (cupChampionId == club?.id) {
          budget += cupPrize;
          lastCupPrize = cupPrize;
        }
      }
    }
    return true;
  }

  /// The transfer list and this club's balance are the server's. Read them
  /// there; a listing is never invented on the phone.
  Future<void> syncServerMarket() async {
    if (!firebaseReady) return;
    final me = club;
    if (me == null) return;
    final remote = await ledger.readListings(seasonId);
    if (remote != null) {
      final live = {for (final r in remote) r.playerId};
      // A listing the server no longer has (sold, or three rounds gone) is
      // off my list too.
      myAsks.removeWhere((id, _) => !live.contains(id));
      final foreign = market.where((l) => l.clubId == -2).toList();
      market
        ..clear()
        ..addAll([
          for (final r in remote) Listing(r.playerId, r.clubId, r.price, 3),
          ...foreign,
        ]);
    }
    final mine = await ledger.readClub(seasonId, me.id);
    if (mine != null) {
      final balance = (mine['budget'] as num?)?.toInt();
      if (balance != null && balance >= 0) budget = balance;
      final ids = (mine['player_ids'] as List?)?.map((e) => '$e').toSet();
      if (ids != null && ids.isNotEmpty) {
        for (final id in ids) {
          if (me.players.any((p) => p.id == id)) continue;
          final owner = clubOfPlayer(id);
          final bought = owner?.players.where((p) => p.id == id).toList();
          if (owner == null || bought == null || bought.isEmpty) continue;
          owner.players.removeWhere((p) => p.id == id);
          me.players.add(bought.first);
        }
        final lost = me.players.where((p) => !ids.contains(p.id)).toList();
        for (final p in lost) {
          me.players.removeWhere((x) => x.id == p.id);
          lineup.removeWhere((k, v) => v == p.id);
        }
      }
    }
    notifyListeners();
    await _persist();
  }

  /// Cup money and the draw come from the server's receipt for a deciding
  /// day. Each receipt is banked once for this club; nothing is recomputed on
  /// the phone. Days settle in order, so an unsettled day stops the walk.
  Future<void> applyServerCupSettlements() async {
    if (!firebaseReady) return; // the demo and the tests simulate locally
    final me = club?.id;
    if (me == null) return;
    var changed = false;
    for (final round in cupSettlementRounds) {
      if (cupSettled.contains(round)) continue;
      final receipt = await ledger.readCupSettlement(seasonId, round);
      if (receipt == null) break;
      cupSettled.add(round);
      final stage = round == 43 ? 4 : (round - 36) ~/ 2;
      final awards = receipt['award_by_club'];
      final mine = awards is Map ? (awards['$me'] as num?)?.toInt() ?? 0 : 0;
      if (mine > 0) {
        budget += mine;
        cupMoneyThisSeason += mine;
        lastCupRoundReward = mine;
      }
      final champion = receipt['champion_id'];
      if (champion is int) {
        cupChampionId = champion;
        cupPrizePaid = true;
        lastCupPrize = champion == me ? mine : 0;
      }
      final pairs = receipt['next_pairs'];
      if (pairs is List && tiesForRound(stage + 1).isEmpty) {
        for (final pair in pairs) {
          if (pair is List && pair.length == 2) {
            cupTies.add(CupTie(stage + 1, pair[0] as int, pair[1] as int));
          }
        }
      }
      cupRound = stage + 1;
      changed = true;
    }
    if (changed) {
      notifyListeners();
      await _persist();
    }
  }

  void _syncSuperCup() {
    if (cupChampionId == null || superWinnerId != null) return;
    if (playedRounds < maxRoundNo) return;
    final leagueChampion = table.isNotEmpty ? table.first.clubId : null;
    if (leagueChampion == null) return;
    superHomeId ??= leagueChampion;
    superAwayId ??= cupChampionId;
    final hc = clubById(superHomeId!);
    final ac = clubById(superAwayId!);
    if (hc == null || ac == null) return;
    final isMine = club != null && (hc.id == club!.id || ac.id == club!.id);
    final res = simulateMatch(
      refereeStrictness: refereeColours.indexOf(referee),
      home: setupFor(hc, human: isMine && hc.id == club!.id),
      away: setupFor(ac, human: isMine && ac.id == club!.id),
      round: 500,
      homeSquad: picksFor(hc, human: isMine && hc.id == club!.id),
      awaySquad: picksFor(ac, human: isMine && ac.id == club!.id),
    );
    var hg = res.homeGoals;
    var ag = res.awayGoals;
    if (hg == ag) {
      final et = playExtraTime(
        home: setupFor(hc, human: isMine && hc.id == club!.id),
        away: setupFor(ac, human: isMine && ac.id == club!.id),
        round: 501,
        homeFatigue: fatigueOf(hc, human: isMine && hc.id == club!.id),
        awayFatigue: fatigueOf(ac, human: isMine && ac.id == club!.id),
      );
      hg += et.homeGoals;
      ag += et.awayGoals;
      superEtHome = et.homeGoals;
      superEtAway = et.awayGoals;
      if (hg == ag) {
        final so = penaltyShootout(
          homeSquad: picksFor(hc, human: isMine && hc.id == club!.id),
          awaySquad: picksFor(ac, human: isMine && ac.id == club!.id),
          homeMorale: moraleOf11(hc, human: isMine && hc.id == club!.id),
          awayMorale: moraleOf11(ac, human: isMine && ac.id == club!.id),
          seed: matchSeed(501, hc.id, ac.id),
        );
        superPenHome = so.homeScore;
        superPenAway = so.awayScore;
        superWinnerId = so.homeScore > so.awayScore ? hc.id : ac.id;
      } else {
        superWinnerId = hg > ag ? hc.id : ac.id;
      }
    } else {
      superWinnerId = hg > ag ? hc.id : ac.id;
    }
    superHomeGoals = hg;
    superAwayGoals = ag;
  }

  // Money and transfers
  int budget = Economy.startingBudget;

  /// The twenty-one clubs playing this season. Starts as the official list and
  /// changes with every season: three go down, three come up.
  List<Club>? _seasonClubs;

  /// The division below: real clubs with generated squads. It is not used to
  /// move clubs between seasons: no promotion, no relegation (D150).
  List<Club> divisionBelow = [];

  /// How many seasons have been played, so promotion changes but stays stable.
  int seasonNumber = 1;

  /// 2026/2027 for the first season, then the years move on.
  String get seasonLabel {
    final y = 2026 + seasonNumber - 1;
    return '$y/${y + 1}';
  }

  /// Mission ids whose reward has already been paid. Persisted; the progress
  /// itself is always recomputed from results, so it cannot drift.
  final Set<String> claimedMissions = {};

  /// Where the club stood after the last round, so a move in the table can be
  /// logged once and not on every tick.
  int lastPosition = 0;

  // ---- Stadium and facilities (OSM: capacity, pitch, training ground) ----
  static const List<int> capacityCost = Economy.capacityCost;
  static const List<int> pitchCost = Economy.pitchCost;
  static const List<int> trainingCost = Economy.trainingCost;
  static const int seatsPerLevel = 8000;
  static const int ticketPrice =
      Economy.ticketPrice; // Egyptian pounds per seat

  int capacityLevel = 0; // 0..3
  int pitchLevel = 0;
  int trainingLevel = 0;
  int capacityBuildDays = 0; // >0 while under construction
  int pitchBuildDays = 0;
  int trainingBuildDays = 0;
  int lastMatchIncome = 0;
  // ---- Fitness, morale, injuries and suspensions ----
  final Map<String, int> fitness = {}; // 0..100, 100 = fresh
  final Map<String, int> morale = {}; // 0..100
  final Map<String, int> injuryDays = {}; // >0 = injured
  final Map<String, int> yellows = {}; // counts toward a one-match ban
  final Map<String, int> banDays = {}; // >0 = suspended

  /// Form is the short run of a player's own performances, separate from
  /// fitness (his legs) and morale (his mood). It starts neutral.
  final Map<String, int> form = {};
  int formPct(String id) => form[id] ?? 50;
  int fitnessPct(String id) => fitness[id] ?? 100;
  int moralePct(String id) => morale[id] ?? 100;
  bool injured(String id) => (injuryDays[id] ?? 0) > 0;
  bool suspended(String id) => (banDays[id] ?? 0) > 0;
  bool available(String id) => !injured(id) && !suspended(id);

  /// The rating an older player has actually lost: nothing before thirty,
  /// then 0.4 of a rating point a year, so a 34-year-old plays two points below
  /// the number on his card.
  double agePenalty(Player p) {
    final age = p.age ?? 26;
    if (age <= 30) return 0;
    return (age - 30) * 0.4;
  }

  /// Rating actually used by the engine: age, fitness, morale and form.
  double effectiveRating(Player p) {
    final base = (ratingOf(p) - agePenalty(p)).clamp(30.0, 99.0);
    final fit = fitnessPct(p.id) / 100.0;
    final fitFactor = 0.85 + 0.15 * fit; // 60% fitness = 0.94
    final mor = moralePct(p.id) / 100.0;
    final morFactor = 0.95 + 0.10 * mor; // mood swings it +-5%
    final formFactor = 0.94 + 0.12 * (formPct(p.id) / 100.0); // 0.94 .. 1.06
    return base * fitFactor * morFactor * formFactor;
  }

  /// Form follows the ratings he actually earned: a good match lifts it, a poor
  /// one drops it, and a man who does not play drifts back to neutral.
  void _tickForm(MatchResult res) {
    final c = club;
    if (c == null) return;
    final xi = lineup.values.toSet();
    for (final p in c.players) {
      final rating = res.ratings[p.id];
      var f = formPct(p.id);
      if (rating != null && xi.contains(p.id)) {
        f += ((rating - 6.5) * 12).round();
      } else {
        f += f < 50 ? 1 : (f > 50 ? -1 : 0);
      }
      form[p.id] = f.clamp(0, 100);
    }
  }

  /// One day of recovery / wear after a round.
  void _tickPlayers({
    required bool won,
    required bool drew,
    required bool lost,
  }) {
    final c = club;
    if (c == null) return;
    final xi = lineup.values.toSet();
    final outcome = won
        ? MatchOutcome.won
        : (drew ? MatchOutcome.drew : MatchOutcome.lost);
    for (final p in c.players) {
      // The same sum the server runs, so a round leaves the squad in one state
      // whether it is worked out here or written by the resolver.
      final day = nextPlayerDay(
        PlayerDayInput(
          fitness: fitnessPct(p.id),
          morale: moralePct(p.id),
          injuryDays: injuryDays[p.id] ?? 0,
          banDays: banDays[p.id] ?? 0,
          played: xi.contains(p.id),
          outcome: outcome,
        ),
      );
      fitness[p.id] = day.fitness;
      morale[p.id] = day.morale;
      injuryDays[p.id] = day.injuryDays;
      banDays[p.id] = day.banDays;
    }
  }

  /// Injuries and suspensions coming out of my own match.
  /// Folds the ratings the engine gave this match into the season average.
  void recordRatings(MatchResult res) {
    for (final e in res.ratings.entries) {
      ratingSum[e.key] = (ratingSum[e.key] ?? 0) + e.value;
      ratingGames[e.key] = (ratingGames[e.key] ?? 0) + 1;
    }
  }

  /// A player's average rating this season, or null before he has played.
  double? averageRating(String playerId) {
    final g = ratingGames[playerId] ?? 0;
    if (g == 0) return null;
    return (ratingSum[playerId] ?? 0) / g;
  }

  /// Every few rounds a random group of legends appears in the buying list,
  /// like OSM's Golden Legends. The draw is seeded by the season start and the
  /// round, so every device in the league sees the same group.
  void dropLegendsIfDue() {
    final r = currentRound - 1;
    if (r <= 0) return;
    if (r % legendDropEvery != 0) return;
    final seenRound = legendDropRound;
    if (seenRound == r) return;
    final pool = LegendPool.all
        .where((p) => !legendSeen.contains(p.id))
        .toList();
    if (pool.isEmpty) return;
    final seed = (seasonStart?.millisecondsSinceEpoch ?? 0) ~/ 86400000 + r;
    final rand = Random(seed);
    pool.shuffle(rand);
    final size =
        LegendPool.minGroup +
        rand.nextInt(LegendPool.maxGroup - LegendPool.minGroup + 1);
    for (final p in pool.take(size)) {
      legendSeen.add(p.id);
      if (market.any((l) => l.playerId == p.id)) continue;
      market.add(
        Listing(p.id, 0, marketValue(p) + LegendPool.priceSurcharge, 3),
      );
    }
    legendDropRound = r;
    notifyListeners();
    _persist();
  }

  int legendDropRound = 0;

  /// Reads this round's result from the league and adopts it.
  ///
  /// The app never computes an official result: the server simulates the
  /// round and writes it. This only reads what the server stored, and shows
  /// "waiting" while nothing has been written yet.
  /// Pulls the market's foreign faces from the server, which decides them.
  Future<void> refreshMarket() async {
    if (!firebaseReady) return;
    final rows = await gameRepo.readMarket(seasonId);
    if (rows.isEmpty) return;
    var changed = false;
    for (final r in rows) {
      final id = '${r['id']}';
      if (foreignPlayers.containsKey(id)) continue;
      final p = Player(
        id: id,
        ar: '${r['name_ar'] ?? ''}',
        en: '${r['name_en'] ?? ''}',
        posAr: '${r['position_ar'] ?? ''}',
        pos: '${r['position'] ?? ''}',
        grp: '${r['group'] ?? 'MID'}',
        age: (r['age'] as num?)?.toInt(),
        nat: '${r['nationality'] ?? ''}',
        rating: (r['rating'] as num?)?.toInt(),
        value: (r['value'] as num?)?.toInt(),
      );
      foreignPlayers[id] = p;
      market.add(Listing(id, -2, p.value ?? marketValue(p), 3));
      changed = true;
    }
    if (changed) {
      notifyListeners();
      _persist();
    }
  }

  /// The last round whose money the server has written for this club.
  int economyRound = 0;

  /// True once the server has paid this club for [round].
  bool serverEconomyOwnsRound(int round) => economyRound >= round;

  /// Takes the club's balance and savings from the server, which is the only
  /// place a round's money is added up.
  Future<void> refreshEconomy() async {
    final mine = club;
    if (mine == null) return;
    final stored = await ledger.readClub(seasonId, mine.id);
    if (stored == null) return;
    final written = (stored['economy_round'] as num?)?.toInt() ?? 0;
    if (written <= economyRound) return;
    economyRound = written;
    final balance = (stored['budget'] as num?)?.toInt();
    if (balance != null) budget = balance;
    final saved = (stored['savings'] as num?)?.toInt();
    if (saved != null) savings = saved;
    // Missions the server has already paid are the ones this club has claimed.
    final claimed = stored['missions_claimed'];
    if (claimed is List) {
      claimedMissions
        ..clear()
        ..addAll(claimed.map((e) => '$e'));
    }
    notifyListeners();
    _persist();
  }

  Future<void> refreshRoundResult() async {
    final mine = myFixture;
    if (mine == null) return;
    final stored = await ledger.read(seasonId, mine.id);
    if (stored == null) {
      roundAwaitingFirstOpen = true;
      notifyListeners();
      return;
    }
    roundAwaitingFirstOpen = false;
    final local = results[mine.id];
    if (local != null &&
        local.homeGoals == stored.homeGoals &&
        local.awayGoals == stored.awayGoals) {
      return;
    }
    results[mine.id] = MatchResult(
      homeId: mine.homeId,
      awayId: mine.awayId,
      homeGoals: stored.homeGoals,
      awayGoals: stored.awayGoals,
      homePossession: local?.homePossession ?? 50,
      homeShots: local?.homeShots ?? 0,
      awayShots: local?.awayShots ?? 0,
      homeOnTarget: local?.homeOnTarget ?? 0,
      awayOnTarget: local?.awayOnTarget ?? 0,
      events: local?.events ?? const [],
      motmAr: local?.motmAr ?? '',
      motmEn: local?.motmEn ?? '',
    );
    notifyListeners();
    _persist();
  }

  /// One played match into the season's own numbers.
  ///
  /// [starters] is the eleven that began the match. Anyone who came on is read
  /// from the match's own substitution events, and each goal's assist comes
  /// from [_assistFor] — one assist per goal, never the scorer himself, and
  /// never counted twice.
  void countMatchInto(MatchResult res, {required Set<String> starters}) {
    final me = club?.id;
    if (me == null) return;
    final appeared = <String>{...starters};
    for (final ev in res.events) {
      if (ev.type != 'sub') continue;
      if (ev.clubId != me) continue;
      final id = ev.playerId;
      if (id != null && id.isNotEmpty) appeared.add(id);
    }
    for (final id in appeared) {
      playerApps[id] = (playerApps[id] ?? 0) + 1;
    }
    for (final ev in res.events) {
      if (ev.type != 'goal') continue;
      if (ev.clubId != me) continue;
      final scorer = ev.playerId;
      if (scorer == null || scorer.isEmpty) continue;
      final assist = _assistFor(res, scorer);
      if (assist == null || assist == scorer) continue;
      playerAssists[assist] = (playerAssists[assist] ?? 0) + 1;
    }
  }

  void _applyDiscipline(MatchResult res) {
    final c = club;
    if (c == null) return;
    recordRatings(res);
    _tickForm(res);
    final r = Random(res.homeGoals * 131 + res.awayGoals * 17 + currentRound);
    // fatigue-driven injuries: the lower the fitness, the higher the risk
    final hurt = <String>[];
    for (final id in lineup.values) {
      final f = fitnessPct(id);
      final risk = ((100 - f) / 100) * 0.06; // معامل الإصابة (قرار ٢٢ ديسمبر)
      if (r.nextDouble() < risk) {
        injuryDays[id] = 1 + r.nextInt(3);
        hurt.add(id);
      }
    }
    // the slot stays empty until the manager picks somebody else
    if (hurt.isNotEmpty) lineup.removeWhere((k, v) => hurt.contains(v));
    // cards: three yellows = one match out, a red = two matches
    for (final ev in res.events) {
      final id = ev.playerId;
      if (id == null) continue;
      if (ev.type == 'card') {
        final y = (yellows[id] ?? 0) + 1;
        if (y >= 3) {
          yellows[id] = 0;
          banDays[id] = 1;
          thirdYellowBan.add(id);
        } else {
          yellows[id] = y;
        }
      } else if (ev.type == 'red') {
        yellows[id] = 0;
        banDays[id] = 2;
        thirdYellowBan.remove(id);
      }
    }
  }

  final Map<String, int> playerGoals = {};
  final Map<String, int> playerApps = {};
  final Map<String, int> playerYellows = {};
  final Map<String, int> playerReds = {};
  int seasonIncome = 0;
  int seasonWages = 0;

  /// Money parked in the savings account. It earns a little every match and
  /// pays nothing while it sits in the club account.
  int savings = 0;
  int savingsEarned = 0;

  /// The savings account earns after every match.
  void applySavingsInterest() {
    final interest = (savings * Economy.savingsRate).round();
    if (interest <= 0) return;
    savings += interest;
    savingsEarned += interest;
  }

  String? depositSavings(int amount) {
    if (amount <= 0) return 'ZERO';
    if (budget < amount) return 'MONEY';
    budget -= amount;
    savings += amount;
    notifyListeners();
    _persist();
    return null;
  }

  String? withdrawSavings(int amount) {
    if (amount <= 0) return 'ZERO';
    if (savings < amount) return 'SHORT';
    savings -= amount;
    budget += amount;
    notifyListeners();
    _persist();
    return null;
  }

  /// Wages paid every round: a share of the squad's market value.
  // ---- Sponsorship: money every round, tied to the league position ----
  int get sponsorIncome {
    final pos = club == null ? 20 : rankOf(club!.id);
    final p = pos <= 0 ? 20 : pos;
    final factor =
        (Economy.sponsorFactorMax - (p - 1) * Economy.sponsorPositionStep)
            .clamp(Economy.sponsorFactorMin, Economy.sponsorFactorMax);
    return (Economy.sponsorBasePerRound * factor).round();
  }

  int seasonSponsor = 0;

  int get roundWages {
    final v = (club?.players ?? const []).fold<int>(
      0,
      (a, p) => a + marketValue(p),
    );
    return (v * Economy.wagesShareOfValue).round();
  }

  final Set<String> bought = {};
  final Set<String> sold = {};

  List<Player> get marketPlayers {
    final mine = club?.players.map((p) => p.id).toSet() ?? <String>{};
    final all = <Player>[];
    for (final c in clubs) {
      for (final p in c.players) {
        if (!mine.contains(p.id)) all.add(p);
      }
    }
    all.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    return all;
  }

  Club? clubOfPlayer(String id) {
    for (final c in clubs) {
      if (c.players.any((p) => p.id == id)) return c;
    }
    return null;
  }

  Player? legendById(String id) => LegendPool.byId(id);

  Player? playerById(String id) {
    final leg = LegendPool.byId(id);
    if (leg != null) return leg;
    final foreign = foreignPlayers[id];
    if (foreign != null) return foreign;
    for (final c in clubs) {
      for (final p in c.players) {
        if (p.id == id) return p;
      }
    }
    return null;
  }

  bool canBuy(Player p) =>
      marketValue(p) > 0 &&
      marketValue(p) <= budget &&
      (club?.players.length ?? 0) < maxSquad;

  bool buy(Player p) {
    final c = club;
    if (c == null || !canBuy(p)) return false;
    final price = marketValue(p);
    budget -= price;
    c.players.add(p);
    bought.add(p.id);
    sold.remove(p.id);
    logClubEvent('transfer', 'شراء ${p.ar} بـ${_money(price)}',
        'Signed ${p.en} for ${_money(price)}');
    notifyListeners();
    _persist();
    return true;
  }

  String? sellBlockedReason(Player p) {
    final c = club;
    if (c == null) return 'NO_CLUB';
    final others = c.players.where((x) => x.id != p.id).toList();
    if (others.length < 13) return 'MIN_SQUAD';
    int count(String g) => others.where((x) => x.grp == g).length;
    if (p.grp == 'GK' && count('GK') < 2) return 'MIN_GK';
    if (p.grp == 'DEF' && count('DEF') < 4) return 'MIN_DEF';
    if (p.grp == 'MID' && count('MID') < 4) return 'MIN_MID';
    if (p.grp == 'FWD' && count('FWD') < 3) return 'MIN_FWD';
    return null;
  }

  int sellPrice(Player p) =>
      (marketValue(p) * Economy.saleProceedsShare).round();

  bool sell(Player p) {
    final c = club;
    if (c == null || sellBlockedReason(p) != null) return false;
    c.players.removeWhere((x) => x.id == p.id);
    final fee = sellPrice(p);
    budget += fee;
    sold.add(p.id);
    logClubEvent('transfer', 'بيع ${p.ar} بـ${_money(fee)}',
        'Sold ${p.en} for ${_money(fee)}');
    bought.remove(p.id);
    lineup.removeWhere((k, v) => v == p.id);
    notifyListeners();
    _persist();
    return true;
  }

  // ---- Transfer market (OSM: list, wait, buyers, offers) ----
  static const int maxAsks = 4; // players you can list at once
  static const int marketSize = 12;

  /// Real Egyptian squads run 30 to 40 players, so a cap of 30 made buying
  /// impossible for every club in the league. OSM documents no maximum.
  static const int maxSquad = 50;
  static const double minAsk = Economy.minAskOfValue; // of the player value
  static const double maxAsk = Economy.maxAskOfValue;
  static const double agentFee = Economy.agentFee;

  final List<Listing> market = [];
  final Map<String, int> myAsks = {}; // playerId -> asking price

  int askPriceFor(Player p) => (marketValue(p) * 1.1).round();

  bool askValid(Player p, int price) {
    final v = marketValue(p);
    if (v <= 0) return false;
    return price >= v * minAsk && price <= v * maxAsk;
  }

  /// Puts a player on the transfer list. He waits there for a buyer; nothing
  /// happens instantly.
  String? listForSale(Player p, int price) {
    if (sellBlockedReason(p) != null) return sellBlockedReason(p);
    if (myAsks.containsKey(p.id)) return 'ALREADY';
    if (myAsks.length >= maxAsks) return 'LIMIT';
    if (!askValid(p, price)) return 'PRICE';
    myAsks[p.id] = price;
    final me = club;
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      uid = null;
    }
    if (firebaseReady && me != null && uid != null) {
      // The market is the server's list, so the player waits there for a real
      // manager instead of being sold by this phone.
      unawaited(
        gameRepo.listPlayer(
          seasonId: seasonId,
          uid: uid,
          clubId: me.id,
          playerId: p.id,
          askPrice: price,
          round: currentRound,
        ),
      );
    }
    notifyListeners();
    _persist();
    return null;
  }

  void unlist(String playerId) {
    myAsks.remove(playerId);
    notifyListeners();
    _persist();
  }

  void ensureMarket() {
    if (market.isEmpty) {
      _refillMarket();
      notifyListeners();
    }
  }

  void refillMarketForTest() => _refillMarket();

  void _refillMarket() {
    final mine = club?.id;
    final r = Random(appNow().millisecondsSinceEpoch % 100000);
    // The market thins out after the halfway point of the season: clubs stop
    // selling and hold what they have (OSM S8/S11).
    final late = currentRound > leagueRounds ~/ 2;
    final target = late ? (marketSize * 0.6).round() : marketSize;
    var guard = 0;
    while (market.length < target && guard++ < 400) {
      final pool = clubs.where((c) => c.id != mine).toList();
      if (pool.isEmpty) break;
      final c = pool[r.nextInt(pool.length)];
      if (c.players.isEmpty) continue;
      final p = c.players[r.nextInt(c.players.length)];
      if (market.any((l) => l.playerId == p.id)) continue;
      final base = marketValue(p);
      if (base <= 0) continue;
      final price = (base * (1.05 + r.nextDouble() * 0.40)).round();
      market.add(Listing(p.id, c.id, price, 3));
    }
  }

  // ---- Foreign signings: a few arrive from abroad every few rounds ----
  static const int foreignEveryRounds = 3;
  static const int foreignPerWave = 2;
  final Map<String, Player> foreignPlayers = {};
  int foreignSeq = 0;
  int lastForeignRound = 0;

  static const List<(String, String, String)> _foreignPool = [
    ('إيمانويل أوكويي', 'Emmanuel Okoye', 'نيجيري'),
    ('كارلوس إدواردو', 'Carlos Eduardo', 'برازيلي'),
    ('ميلوش بتروفيتش', 'Milos Petrovic', 'صربي'),
    ('أمادو ديالو', 'Amadou Diallo', 'سنغالي'),
    ('يوسف بن علي', 'Youssef Ben Ali', 'مغربي'),
    ('كريم السعيدي', 'Karim Saidi', 'تونسي'),
    ('دييغو كاردوزو', 'Diego Cardozo', 'أوروغوياني'),
    ('جون مينساه', 'John Mensah', 'غاني'),
    ('لوكاس فييرا', 'Lucas Vieira', 'برازيلي'),
    ('أنطونيو ريفاس', 'Antonio Rivas', 'كولومبي'),
  ];

  static const Map<String, (String, String)> _foreignPos = {
    'GK': ('حارس مرمى', 'GK'),
    'DEF': ('مدافع', 'CB'),
    'MID': ('وسط', 'CM'),
    'FWD': ('مهاجم', 'ST'),
  };

  /// The middle price of the Egyptians who play the same line at about the
  /// same rating. A generated signing is priced inside that range, not above
  /// the whole league.
  int _comparableValue(String grp, int rating) {
    final vals = <int>[];
    for (final c in clubs) {
      for (final p in c.players) {
        if (p.grp != grp) continue;
        if (((p.rating ?? 50) - rating).abs() > 3) continue;
        final v = marketValue(p);
        if (v > 0) vals.add(v);
      }
    }
    if (vals.isEmpty) return 0;
    vals.sort();
    return vals[vals.length ~/ 2];
  }

  /// Two new faces from abroad land in the market every few rounds.
  void _addForeignPlayers(Random r) {
    if (currentRound - lastForeignRound < foreignEveryRounds) return;
    lastForeignRound = currentRound;
    const groups = ['GK', 'DEF', 'MID', 'FWD'];
    for (var i = 0; i < foreignPerWave; i++) {
      final pick = _foreignPool[r.nextInt(_foreignPool.length)];
      final grp = groups[r.nextInt(groups.length)];
      final pos = _foreignPos[grp]!;
      final id = 'fr-${foreignSeq++}';
      final rating = 62 + r.nextInt(16);
      // Age is chosen so the value formula lands on what the league already
      // pays for that line at that rating.
      final ref = _comparableValue(grp, rating);
      var age = 20 + r.nextInt(12);
      if (ref > 0) {
        final posFactor = switch (grp) {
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
      final p = Player(
        id: id,
        ar: pick.$1,
        en: pick.$2,
        posAr: pos.$1,
        pos: pos.$2,
        grp: grp,
        age: age,
        nat: pick.$3,
        rating: rating,
      );
      final base = marketValue(p);
      if (base <= 0) continue;
      foreignPlayers[id] = p;
      market.add(
        Listing(id, -2, (base * (0.95 + r.nextDouble() * 0.20)).round(), 3),
      );
      if (rating >= 88) {
        Notifications.I.push(GameNotices.legend(p.ar, p.en, rating));
      }
    }
  }

  /// One day passes: listings age, some get bought by other clubs, and the
  /// players on my list may find a buyer. Price drives the odds.
  void _tickMarket() {
    final r = Random(
      appNow().millisecondsSinceEpoch ~/ 1000 + currentRound,
    );
    // A listed player has three rounds on the market. When they run out he
    // goes back to his club, exactly as the decision says: bought, or three
    // rounds, whichever comes first.
    for (final l in market) {
      l.daysLeft--;
    }
    market.removeWhere((l) => l.daysLeft <= 0);

    // Nothing sells itself. A listed player waits for a real manager to buy
    // him through the server; the game never invents a buyer or money.
    _refillMarket();
    _addForeignPlayers(r);
    // A number on a man who already moved somewhere else is dead weight.
    pruneOffers();
  }

  /// Buys a listed player outright at the price the club put on him.
  ///
  /// محمد: «أشتريه بنفس السعر» — a club that named a price does not then turn
  /// that price down. Saying no belongs to negotiation only, on an offer below
  /// the listed price. The server settles the same way (settleTransfer at the
  /// listed price), so the demo and the server follow one rule.
  String makeOffer(Listing l) {
    if (budget < l.price) return 'MONEY';
    if ((club?.players.length ?? 0) >= maxSquad) return 'FULL';
    final p = playerById(l.playerId);
    if (p == null) {
      market.remove(l);
      notifyListeners();
      return 'GONE';
    }
    budget -= l.price;
    final from = clubById(l.clubId);
    from?.players.removeWhere((x) => x.id == p.id);
    club?.players.add(p);
    bought.add(p.id);
    sold.remove(p.id);
    market.remove(l);
    // One road closing closes the other: no numbers stay on a man who moved.
    _closeOffersFor(p.id);
    _logDeal(
      playerId: p.id,
      amount: l.price,
      fromClubId: l.clubId,
      toClubId: club?.id ?? -1,
    );
    myAsks.remove(p.id);
    logClubEvent(
      'transfer',
      'شراء ${p.ar} بـ${_money(l.price)}',
      'Bought ${p.en} for ${_money(l.price)}',
    );
    _refillMarket();
    notifyListeners();
    _persist();
    return 'DONE';
  }

  /// The market row for a player, if he is on the list. Only a listed player
  /// has a price to buy at, so only he can be bought outright.
  Listing? listingFor(String playerId) {
    for (final l in market) {
      if (l.playerId == playerId) return l;
    }
    return null;
  }

  /// True when the player already wears this club's shirt: no offer and no
  /// purchase, only his own page.
  bool isMine(String playerId) =>
      club?.players.any((p) => p.id == playerId) ?? false;

  /// Buys a player at his listed price, from wherever the manager is looking
  /// at him — the market, the scorers, the stats tabs. A player with no price
  /// on him cannot be bought outright: he is reached with an offer instead.
  Future<String> buyListed(Player p) async {
    if (isMine(p.id)) return 'MINE';
    final listing = listingFor(p.id);
    if (listing == null) return 'NOT_LISTED';
    return requestBuy(listing);
  }

  /// Asks the server to buy a listed player for this club. The demo keeps the
  /// local offer; with Firebase the phone only asks and the server settles.
  Future<String> requestBuy(Listing l) async {
    if (!firebaseReady) return makeOffer(l);
    final me = club;
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      uid = null;
    }
    if (me == null || uid == null) return 'GONE';
    if (budget < l.price) return 'MONEY';
    if (me.players.length >= maxSquad) return 'FULL';
    final sent = await gameRepo.requestPurchase(
      seasonId: seasonId,
      uid: uid,
      clubId: me.id,
      playerId: l.playerId,
      price: l.price,
    );
    return sent ? 'ASKED' : 'FAILED';
  }


  // ---- Offers (OSM): negotiate with the club that owns the player ----
  //
  // A listed player can be bought outright at his listed price (that is
  // requestBuy above) or reached with a number of your own. Either road stays
  // open until one of them closes, and closing one closes the other.

  /// Every number on the table, mine and the ones sent to me.
  final List<Offer> offers = [];

  /// Nothing is held while an offer is open: محمد (٢٤ ديسمبر ٢٠٢٦، ٥:١٢ ص)
  /// — «الفلوس مبتتخصمش وقت ما يبعت العرض، بتتخصم بس لما العرض يتقبل». Kept as
  /// a zero so a screen that used to show a held figure shows none.
  int get reservedMoney => 0;

  /// What is free to offer: the whole balance.
  int get availableMoney => budget;

  List<Offer> get outgoingOffers => [
    for (final o in offers)
      if (o.status == OfferStatus.open && o.fromClubId == (club?.id ?? -1)) o,
  ];

  List<Offer> get incomingOffers => [
    for (final o in offers)
      if (o.status == OfferStatus.open && o.toClubId == (club?.id ?? -1)) o,
  ];

  /// The last number on the table for one player, whichever side proposed it.
  Offer? liveOfferFor(String playerId) {
    for (final o in offers) {
      if (o.status != OfferStatus.open) continue;
      if (o.playerId != playerId) continue;
      return o;
    }
    return null;
  }

  void _replaceOffer(Offer o) {
    final at = offers.indexWhere((x) => x.id == o.id);
    if (at < 0) {
      offers.add(o);
    } else {
      offers[at] = o;
    }
  }

  /// Closes every open number on a player, the moment he moves.
  void _closeOffersFor(String playerId, {String? except}) {
    for (var i = 0; i < offers.length; i++) {
      final o = offers[i];
      if (o.status != OfferStatus.open) continue;
      if (o.playerId != playerId) continue;
      if (o.id == except) continue;
      offers[i] = o.copyWith(status: OfferStatus.withdrawn);
    }
  }

  String? _offerUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  String _offerCode(OfferRejection r) => switch (r) {
    OfferRejection.overAvailable => 'MONEY',
    OfferRejection.squadFull => 'FULL',
    OfferRejection.ownPlayer => 'OWN',
    OfferRejection.alreadyClosed => 'CLOSED',
    OfferRejection.playerGone => 'GONE',
    _ => 'BAD',
  };

  /// Puts a number on another club's player. Nothing leaves the account: the
  /// amount is held until the club answers.
  Future<String> placeOffer(Player p, int amount) async {
    final me = club;
    if (me == null) return 'GONE';
    final owner = clubOfPlayer(p.id);
    if (owner == null) return 'GONE';
    final check = canPlaceOffer(
      fromClubId: me.id,
      toClubId: owner.id,
      amount: amount,
      budget: budget,
      offers: offers,
      buyerSquadSize: me.players.length,
      maxSquad: maxSquad,
    );
    if (!check.ok) return _offerCode(check.rejection);
    final id = 'o${appNow().millisecondsSinceEpoch}${offers.length}';
    final offer = Offer(
      id: id,
      playerId: p.id,
      fromClubId: me.id,
      toClubId: owner.id,
      amount: amount,
      proposedByClubId: me.id,
      round: currentRound,
    );
    offers.add(offer);
    logClubEvent(
      'offer',
      'عرض على ${p.ar} بـ${_money(amount)}',
      'Offer for ${p.en} at ${_money(amount)}',
    );
    final uid = _offerUid();
    if (firebaseReady && uid != null) {
      unawaited(
        gameRepo.placeOffer(
          seasonId: seasonId,
          uid: uid,
          clubId: me.id,
          playerId: p.id,
          sellerClubId: owner.id,
          amount: amount,
          offerId: id,
          round: currentRound,
        ),
      );
      notifyListeners();
      _persist();
      return 'SENT';
    }
    // No server in the demo: the club at the other end answers from its own
    // valuation of the man, the same way the server would.
    final answer = aiAnswersOffer(amount: amount, value: marketValue(p));
    notifyListeners();
    _persist();
    if (answer == AiAnswer.accept) {
      final done = acceptOffer(offer);
      return done == 'DONE' ? 'DONE' : done;
    }
    if (answer == AiAnswer.reject) {
      // The club said no: the same path a manager's no takes, so the log
      // carries it either way.
      rejectOffer(offer);
      return 'REJECT';
    }
    return 'SENT';
  }

  /// Says yes to a number that is on the table. The buying side pays, the
  /// selling side is paid after the agent's cut, and the player moves.
  String acceptOffer(Offer offer) {
    final me = club;
    if (me == null) return 'GONE';
    if (offer.status != OfferStatus.open) return 'CLOSED';
    if (offer.fromClubId != me.id && offer.toClubId != me.id) return 'GONE';
    final buyer = clubById(offer.fromClubId);
    final seller = clubById(offer.toClubId);
    final p = playerById(offer.playerId);
    if (buyer == null || seller == null || p == null) {
      _replaceOffer(offer.copyWith(status: OfferStatus.withdrawn));
      notifyListeners();
      _persist();
      return 'GONE';
    }
    final iAmBuyer = offer.fromClubId == me.id;
    final owns = seller.players.any((x) => x.id == offer.playerId);
    // When this club is the one saying yes, the same guards the server runs
    // apply here. When the other club already said yes (the demo has no
    // server), only the settlement is left.
    if (offer.answererClubId == me.id) {
      final check = canAnswerOffer(
        offer: offer,
        clubId: me.id,
        budget: budget,
        offers: offers,
        answererSquadSize: me.players.length,
        sellerOwnsPlayer: owns,
        maxSquad: maxSquad,
      );
      if (!check.ok) return _offerCode(check.rejection);
    }
    final out = settleOffer(
      offer: offer,
      buyerBudget: iAmBuyer ? budget : offer.amount,
      sellerBudget: iAmBuyer ? 0 : budget,
      buyerSquadSize: buyer.players.length,
      sellerSquadSize: seller.players.length,
      sellerOwnsPlayer: owns,
      maxSquad: maxSquad,
    );
    if (out.receipt == null) return 'REFUSED';
    final r = out.receipt!;
    seller.players.removeWhere((x) => x.id == offer.playerId);
    buyer.players.add(p);
    if (iAmBuyer) {
      budget = r.buyerBudgetAfter;
      bought.add(p.id);
      sold.remove(p.id);
      logClubEvent(
        'transfer',
        'شراء ${p.ar} بـ${_money(r.price)}',
        'Bought ${p.en} for ${_money(r.price)}',
      );
    } else {
      budget = r.sellerBudgetAfter;
      bought.remove(p.id);
      sold.add(p.id);
      lineup.removeWhere((k, v) => v == p.id);
      logClubEvent(
        'transfer',
        'بيع ${p.ar} بـ${_money(r.price)}',
        'Sold ${p.en} for ${_money(r.price)}',
      );
    }
    logClubEvent(
      'offer',
      'العرض اتقبل: ${p.ar} بـ${_money(r.price)}',
      'Offer accepted: ${p.en} at ${_money(r.price)}',
    );
    _logDeal(
      playerId: offer.playerId,
      amount: r.price,
      fromClubId: offer.fromClubId,
      toClubId: offer.toClubId,
    );
    _replaceOffer(offer.copyWith(status: OfferStatus.accepted));
    _closeOffersFor(offer.playerId, except: offer.id);
    market.removeWhere((l) => l.playerId == offer.playerId);
    myAsks.remove(offer.playerId);
    notifyListeners();
    _persist();
    return 'DONE';
  }

  /// Says no. The player stays where he is and the money is free again.
  String rejectOffer(Offer offer) {
    final me = club;
    if (me == null) return 'GONE';
    if (offer.status != OfferStatus.open) return 'CLOSED';
    if (offer.fromClubId != me.id && offer.toClubId != me.id) return 'GONE';
    _replaceOffer(offer.copyWith(status: OfferStatus.rejected));
    final about = playerById(offer.playerId);
    logClubEvent(
      'offer',
      'العرض اترفض: ${about?.ar ?? ''}',
      'Offer turned down: ${about?.en ?? ''}',
    );
    final uid = _offerUid();
    if (firebaseReady && uid != null) {
      unawaited(
        gameRepo.answerOffer(
          seasonId: seasonId,
          uid: uid,
          clubId: me.id,
          offerId: offer.id,
          decision: 'reject',
        ),
      );
    }
    notifyListeners();
    _persist();
    return 'REJECT';
  }

  /// Answers with a number of your own. The other club then has to answer it,
  /// and so on until one of the two says yes.
  String counterOfferWith(Offer offer, int amount) {
    final me = club;
    if (me == null) return 'GONE';
    if (offer.status != OfferStatus.open) return 'CLOSED';
    if (amount <= 0) return 'BAD';
    if (amount == offer.amount) return 'BAD';
    if (offer.fromClubId != me.id && offer.toClubId != me.id) return 'GONE';
    if (offer.fromClubId == me.id) {
      final check = canAnswerOffer(
        offer: offer.copyWith(amount: amount),
        clubId: me.id,
        budget: budget,
        offers: offers,
        answererSquadSize: me.players.length,
        sellerOwnsPlayer: true,
        maxSquad: maxSquad,
      );
      if (!check.ok) return _offerCode(check.rejection);
    }
    final next = counterOffer(
      from: offer,
      clubId: me.id,
      amount: amount,
      id: '${offer.id}c${offers.length}',
      round: currentRound,
    );
    _replaceOffer(offer.copyWith(status: OfferStatus.countered));
    offers.add(next);
    final about = playerById(next.playerId);
    logClubEvent(
      'offer',
      'عرض مضاد على ${about?.ar ?? ''} بـ${_money(amount)}',
      'Counter offer for ${about?.en ?? ''} at ${_money(amount)}',
    );
    final uid = _offerUid();
    if (firebaseReady && uid != null) {
      unawaited(
        gameRepo.answerOffer(
          seasonId: seasonId,
          uid: uid,
          clubId: me.id,
          offerId: offer.id,
          decision: 'counter',
          amount: amount,
        ),
      );
      notifyListeners();
      _persist();
      return 'SENT';
    }
    // Demo: the club that proposed the last number answers the new one.
    final p = playerById(next.playerId);
    final answer = p == null
        ? AiAnswer.none
        : aiAnswersOffer(amount: next.amount, value: marketValue(p));
    if (answer == AiAnswer.accept) {
      final done = acceptOffer(next);
      return done == 'DONE' ? 'DONE' : done;
    }
    if (answer == AiAnswer.reject) {
      _replaceOffer(next.copyWith(status: OfferStatus.rejected));
    }
    notifyListeners();
    _persist();
    return 'SENT';
  }

  /// Pulls back a number you put on the table. The money is free at once.
  String withdrawOffer(Offer offer) {
    final me = club;
    if (me == null) return 'GONE';
    if (offer.status != OfferStatus.open) return 'CLOSED';
    if (offer.proposedByClubId != me.id) return 'BAD';
    _replaceOffer(offer.copyWith(status: OfferStatus.withdrawn));
    final about = playerById(offer.playerId);
    logClubEvent(
      'offer',
      'سحبنا العرض على ${about?.ar ?? ''}',
      'Offer withdrawn: ${about?.en ?? ''}',
    );
    final uid = _offerUid();
    if (firebaseReady && uid != null) {
      unawaited(
        gameRepo.answerOffer(
          seasonId: seasonId,
          uid: uid,
          clubId: me.id,
          offerId: offer.id,
          decision: 'withdraw',
        ),
      );
    }
    notifyListeners();
    _persist();
    return 'WITHDRAWN';
  }

  /// Drops numbers on men who are no longer where the offer says they are.
  void pruneOffers() {
    var changed = false;
    for (var i = 0; i < offers.length; i++) {
      final o = offers[i];
      if (o.status != OfferStatus.open) continue;
      final seller = clubById(o.toClubId);
      final buyer = clubById(o.fromClubId);
      final gone =
          seller == null ||
          buyer == null ||
          !seller.players.any((x) => x.id == o.playerId) ||
          buyer.players.any((x) => x.id == o.playerId);
      if (!gone) continue;
      offers[i] = o.copyWith(status: OfferStatus.withdrawn);
      changed = true;
    }
    if (changed) {
      notifyListeners();
      _persist();
    }
  }

  String? lastSaleNote;

  // Training and development
  String trainingFocus = 'MID'; // the line the coaches work with this week

  /// Six training slots, four open from the start. The fifth opens with the
  /// training ground at level 1, the sixth at level 2. Each slot is one coach
  /// working with one player at a time.
  final List<TrainingSession?> sessions = List.generate(6, (_) => null);

  /// Points each player has banked toward his next +1, 0..99.
  final Map<String, int> trainPoints = {};

  /// Sessions a player has already done today: the repeat factor falls off.
  final Map<String, int> _sessionsToday = {};
  String _sessionsDay = '';

  static const List<String> coachGroups = [
    'GK',
    'DEF',
    'MID',
    'FWD',
    'ANY',
    'ANY',
  ];

  int get trainingSlotsAvailable =>
      4 + (trainingLevel >= 1 ? 1 : 0) + (trainingLevel >= 2 ? 1 : 0);

  /// The session length falls with every level of the training ground.
  Duration get sessionLength =>
      Duration(minutes: const [120, 105, 90, 75][trainingLevel.clamp(0, 3)]);

  /// 1% of what the player is worth, never below 30,000 and never above
  /// 250,000 Egyptian pounds.
  int sessionCostFor(Player p) => (marketValue(p) * Economy.playerUpkeepShare)
      .round()
      .clamp(Economy.playerUpkeepMin, Economy.playerUpkeepMax);

  /// Age is the biggest factor: the young improve fast, the old barely.
  double ageFactor(Player p) {
    final age = p.age ?? 26;
    if (age <= 21) return 1.4;
    if (age <= 25) return 1.0;
    if (age <= 28) return 0.7;
    return 0.4;
  }

  /// The repeat factor for the next session the player does today.
  double repeatFactor(String playerId) {
    final n = _sessionsToday[playerId] ?? 0;
    const table = [1.0, 0.7, 0.5, 0.35];
    return n < table.length ? table[n] : 0.2;
  }

  /// What one session is worth for this player right now.
  int sessionPointsFor(Player p) =>
      (20 * ageFactor(p) * trainingQuality * repeatFactor(p.id)).round();

  bool get trainingBusy => sessions.any((s) => s != null && !s.claimed);

  int get readyTrainingCount =>
      sessions.where((s) => s != null && s.settled && !s.claimed).length;

  /// Puts a player with a coach. Returns an error code, or null when the
  /// session started.
  String? startTraining(int slot, Player p) {
    if (slot < 0 || slot >= 6) return 'SLOT';
    if (slot >= trainingSlotsAvailable) return 'LOCKED';
    if (sessions[slot] != null) return 'SLOT';
    if (injured(p.id)) return 'INJURED';
    if (sessions.any((x) => x != null && !x.claimed && x.playerId == p.id)) {
      return 'BUSY';
    }
    final coach = coachGroups[slot];
    if (coach != 'ANY' && p.grp != coach) return 'POS';
    final cost = sessionCostFor(p);
    if (budget < cost) return 'MONEY';
    budget -= cost;
    final now = appNow();
    sessions[slot] = TrainingSession(
      slot: slot,
      coach: coach,
      playerId: p.id,
      startedAt: now,
      endsAt: now.add(sessionLength),
      cost: cost,
      points: sessionPointsFor(p),
    );
    _sessionsDay = todayKey;
    _sessionsToday[p.id] = (_sessionsToday[p.id] ?? 0) + 1;
    notifyListeners();
    _persist();
    return null;
  }

  /// Cancelling is free for the first five minutes, then impossible.
  bool cancelTraining(int slot) {
    final x = sessions[slot];
    if (x == null || x.settled) return false;
    if (appNow().difference(x.startedAt) > const Duration(minutes: 5)) {
      return false;
    }
    budget += x.cost;
    sessions[slot] = null;
    final n = (_sessionsToday[x.playerId] ?? 1) - 1;
    _sessionsToday[x.playerId] = n < 0 ? 0 : n;
    notifyListeners();
    _persist();
    return true;
  }

  /// A session pays out the moment its time is up, whether the app was open
  /// or not. "استلم" only reveals it.
  void settleTraining() {
    final now = appNow();
    if (_sessionsDay != todayKey) {
      _sessionsToday.clear();
      _sessionsDay = todayKey;
    }
    var changed = false;
    for (var i = 0; i < sessions.length; i++) {
      final x = sessions[i];
      if (x == null || x.settled) continue;
      if (now.isBefore(x.endsAt)) continue;
      final p = playerById(x.playerId);
      if (p != null) {
        final cur = (trainPoints[p.id] ?? 0) + x.points;
        if (cur >= 100) {
          if ((boosts[p.id] ?? 0) < 8) boosts[p.id] = (boosts[p.id] ?? 0) + 1;
          trainPoints[p.id] = cur - 100;
          x.gainedRating = true;
        } else {
          trainPoints[p.id] = cur;
        }
      }
      x.settled = true;
      if (p != null) {
        logClubEvent(
          'training',
          x.gainedRating
              ? 'تدريب: ${p.ar} +1 تقييم'
              : 'تدريب: ${p.ar} +${x.points} نقطة',
          x.gainedRating
              ? 'Training: ${p.en} +1 rating'
              : 'Training: ${p.en} +${x.points} points',
        );
      }
      changed = true;
    }
    if (changed) {
      notifyListeners();
      _persist();
    }
  }

  /// Takes the finished session off the slot.
  void claimTraining(int slot) {
    final x = sessions[slot];
    if (x == null || !x.settled) return;
    sessions[slot] = null;
    notifyListeners();
    _persist();
  }

  Timer? _marketClock;

  /// The transfer list restocks through the day, not only at the day tick.
  void startMarketClock() {
    if (_marketClock != null) return;
    _marketClock = Timer.periodic(const Duration(hours: 3), (_) {
      if (schedule.isEmpty || club == null) return;
      _refillMarket();
      _addForeignPlayers(Random(appNow().millisecondsSinceEpoch ~/ 1000));
      notifyListeners();
    });
  }

  Timer? _sessions;

  /// The clock that pays sessions out and raises the empty-slot notice once a
  /// day.
  void startSessions() {
    if (_sessions != null) return;
    _sessions = Timer.periodic(const Duration(seconds: 20), (_) {
      settleTraining();
    });
    settleTraining();
  }

  int devPoints = 3;
  final Map<String, int> boosts = {}; // playerId -> rating boost

  /// رصيد نقاط التقدّم اللي لسه ما اتحولش لتقييم.
  int devProgress = 0;

  /// تطوير الودية المتراكم لكل لاعب (بيتقرب لأقرب نقطة في التقييم).
  final Map<String, double> friendlyGain = {};
  final Map<String, int> progress = {}; // playerId -> 0..9 toward next +1

  int ratingOf(Player p) => ((p.rating ?? 50) +
          (boosts[p.id] ?? 0) +
          (friendlyGain[p.id] ?? 0).round())
      .clamp(30, 99);

  /// One value formula for every screen: rating drives it, age and position
  /// nudge it. 44-rated ≈ 160k, 83-rated ≈ 2.6M Egyptian pounds.
  int marketValue(Player p) {
    final r = ratingOf(p).clamp(30, 99).toDouble();
    final age = p.age ?? 26;
    final ageFactor = (1 - (age - 24) * 0.022).clamp(0.55, 1.25);
    final posFactor = switch (p.grp) {
      'FWD' => 1.10,
      'MID' => 1.00,
      'DEF' => 0.95,
      _ => 0.88,
    };
    final v = 0.0094 * pow(r, 4.4) * ageFactor * posFactor;
    return (v / 10000).round() * 10000;
  }

  int get playedRounds => (currentRound - 1).clamp(0, leagueRounds);

  int get myWins {
    final c = club;
    if (c == null) return 0;
    var n = 0;
    for (final f in schedule) {
      final r = results[f.id];
      if (r == null) continue;
      final mine = f.homeId == c.id
          ? r.homeGoals
          : (f.awayId == c.id ? r.awayGoals : null);
      if (mine == null) continue;
      final other = f.homeId == c.id ? r.awayGoals : r.homeGoals;
      if (mine > other) n++;
    }
    return n;
  }

  int get myLosses {
    final c = club;
    if (c == null) return 0;
    var n = 0;
    for (final f in schedule) {
      final r = results[f.id];
      if (r == null) continue;
      final mine = f.homeId == c.id
          ? r.homeGoals
          : (f.awayId == c.id ? r.awayGoals : null);
      if (mine == null) continue;
      final other = f.homeId == c.id ? r.awayGoals : r.homeGoals;
      if (mine < other) n++;
    }
    return n;
  }

  bool isStarting(Player p) => startingXI.any((x) => x.id == p.id);

  int fitnessOf(Player p) => fitnessPct(p.id);

  int moraleOf(Player p) => moralePct(p.id);

  int goalsOf(Player p) {
    final c = club;
    if (c == null) return 0;
    var n = 0;
    for (final f in schedule) {
      if (f.homeId != c.id && f.awayId != c.id) continue;
      final r = results[f.id];
      if (r == null) continue;
      for (final e in r.events) {
        if (e.type != 'goal') continue;
        if (e.textAr.contains(p.ar)) n++;
      }
    }
    return n;
  }

  int appsOf(Player p) =>
      isStarting(p) ? playedRounds : (playedRounds - 2).clamp(0, leagueRounds);

  int get squadFitness {
    final ps = club?.players ?? const <Player>[];
    if (ps.isEmpty) return 0;
    return (ps.map(fitnessOf).reduce((a, b) => a + b) / ps.length).round();
  }

  int get squadMorale {
    final ps = club?.players ?? const <Player>[];
    if (ps.isEmpty) return 0;
    return (ps.map(moraleOf).reduce((a, b) => a + b) / ps.length).round();
  }

  void setTrainingFocus(String v) {
    trainingFocus = v;
    notifyListeners();
    _persist();
  }

  /// نقطة التطوير اليومية (قرار ٢٢ ديسمبر): +١٠ نقاط تقدّم، وسقف تقييم
  /// اللاعب +٦ من التطوير. الرقمين في مكان واحد عشان يتغيروا في سطر.
  static const int devProgressPerDay = 10;
  static const int devProgressPerBoost = 10; // ١٠ تقدّم = +١ تقييم
  static const int devBoostCap = 6; // أقصى +٦ تقييم من التطوير

  bool spendDevPoint(Player p) {
    if (devPoints <= 0) return false;
    if ((boosts[p.id] ?? 0) >= devBoostCap) return false;
    devPoints--;
    logClubEvent('development', 'تطوير: ${p.ar}', 'Development: ${p.en}');
    devProgress += devProgressPerDay;
    while (devProgress >= devProgressPerBoost &&
        (boosts[p.id] ?? 0) < devBoostCap) {
      devProgress -= devProgressPerBoost;
      boosts[p.id] = (boosts[p.id] ?? 0) + 1;
    }
    notifyListeners();
    _persist();
    return true;
  }

  /// Training for every club in the league, the same function and the same
  /// numbers. My club trains through the sessions its manager starts; every
  /// other club runs one session a day for each of its players.
  void _applyTraining() {
    final league = this.league;
    if (league == null) return;
    final mine = club;
    for (final c in league.clubs) {
      if (mine != null && c.id == mine.id) continue;
      final quality = 1 + 0.10 * _aiTrainingLevel(c);
      for (final p in c.players) {
        if (injured(p.id)) continue;
        final age = p.age ?? 26;
        final ageF = age <= 21
            ? 1.4
            : (age <= 25 ? 1.0 : (age <= 28 ? 0.7 : 0.4));
        final pts = (20 * ageF * quality).round();
        final cur = (progress[p.id] ?? 0) + pts;
        if (cur >= 100) {
          if ((boosts[p.id] ?? 0) < 8) boosts[p.id] = (boosts[p.id] ?? 0) + 1;
          progress[p.id] = cur - 100;
        } else {
          progress[p.id] = cur;
        }
      }
    }
    devPoints++;
  }

  /// Every club outside mine keeps its own money, its own ground and its own
  /// plan, so the same mechanics run for it. Built from the league's own
  /// strength order; nothing here is invented per screen.
  final Map<int, AiClub> aiClubs = {};

  AiClub? aiClubOf(int clubId) => aiClubs[clubId];

  void _initAiClubs() {
    final league = this.league;
    if (league == null) return;
    if (aiClubs.isNotEmpty) return;
    final order = [...league.clubs]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    for (var i = 0; i < order.length; i++) {
      final c = order[i];
      final level = i < 3 ? 3 : (i < 7 ? 2 : (i < 14 ? 1 : 0));
      final r = Random(c.id * 7919);
      final f = formations[r.nextInt(formations.length)];
      final plan = gamePlans[r.nextInt(gamePlans.length)];
      aiClubs[c.id] = AiClub(
        budget:
            Economy.aiStartingBudget +
            ((c.rating ?? 50) * Economy.aiStartingBudgetPerRating).round(),
        capacityLevel: level,
        pitchLevel: level,
        trainingLevel: level,
        formation: f.code,
        plan: plan.id,
        inCamp: r.nextDouble() < 0.25,
      );
    }
  }

  /// One day for the clubs outside mine: gate money in, wages out, and every
  /// so often a facility goes up a level.
  void _tickAiClubs() {
    final league = this.league;
    if (league == null) return;
    _initAiClubs();
    final mine = club?.id;
    for (final c in league.clubs) {
      if (c.id == mine) continue;
      final a = aiClubs[c.id];
      if (a == null) continue;
      final income =
          Economy.aiIncomeBase +
          ((c.rating ?? 50) * Economy.aiIncomePerRating).round() +
          a.pitchLevel * Economy.aiIncomePerPitchLevel;
      final wages =
          Economy.aiWagesBase +
          ((c.rating ?? 50) * Economy.aiWagesPerRating).round();
      a.budget += income - wages;
      final r = Random(c.id * 31 + currentRound);
      if (a.budget > 12000000 && r.nextDouble() < 0.25) {
        if (a.trainingLevel < 3) {
          a.trainingLevel++;
          a.budget -= 4000000;
        } else if (a.capacityLevel < 3) {
          a.capacityLevel++;
          a.budget -= 5000000;
        } else if (a.pitchLevel < 3) {
          a.pitchLevel++;
          a.budget -= 5000000;
        }
      }
    }
  }

  /// The training ground a club other than mine works with, from where the
  /// club sits in the league's own strength order.
  int _aiTrainingLevel(Club c) {
    _initAiClubs();
    return aiClubs[c.id]?.trainingLevel ?? 0;
  }

  // ---------- stadium ----------
  int get baseCapacity => 18000 + ((club?.rating ?? 50) * 600).round();

  /// What the manager calls his ground. Empty means the club's own name.
  String? stadiumName;

  String stadiumTitle(bool arabic) {
    final named = stadiumName?.trim() ?? '';
    if (named.isNotEmpty) return named;
    final c = club;
    if (c == null) return arabic ? 'الاستاد' : 'Stadium';
    return arabic ? 'استاد ${c.ar}' : '${c.en} Stadium';
  }

  void setStadiumName(String name) {
    stadiumName = name.trim();
    notifyListeners();
    _persist();
  }

  // ---------- the manager and his club ----------
  /// What the manager is called on screen. Empty means the plain word.
  String? managerName;

  /// What the manager calls his own club. Empty means the club's real name,
  /// which never changes: the league still knows the club by it.
  String? clubNicknameAr;
  String? clubNicknameEn;

  /// A name long enough to break a header is refused, not cut.
  static const int nameMaxLength = 24;

  String managerTitle(bool arabic) {
    final named = managerName?.trim() ?? '';
    if (named.isNotEmpty) return named;
    return arabic ? 'المدير' : 'Manager';
  }

  /// The name this manager gave his club, or the club's own name.
  String clubTitle(bool arabic) {
    final named = (arabic ? clubNicknameAr : clubNicknameEn)?.trim() ?? '';
    if (named.isNotEmpty) return named;
    final c = club;
    if (c == null) return arabic ? 'النادي' : 'Club';
    return arabic ? c.ar : c.en;
  }

  /// The club's real name. Anything that talks about the league, a result or
  /// another club keeps using this one.
  String clubRealTitle(bool arabic) {
    final c = club;
    if (c == null) return arabic ? 'النادي' : 'Club';
    return arabic ? c.ar : c.en;
  }

  String? _nameRefusal(String name) {
    if (name.isEmpty) return 'EMPTY';
    if (name.runes.length > nameMaxLength) return 'LONG';
    return null;
  }

  /// Renames this manager's club on screen. It costs nothing and it does not
  /// touch the real club: the league, the table and the results keep the club
  /// it always was.
  String? renameClub(String arabic, {String? english}) {
    final name = arabic.trim();
    final refusal = _nameRefusal(name);
    if (refusal != null) return refusal;
    final en = english?.trim() ?? '';
    if (en.isNotEmpty) {
      final other = _nameRefusal(en);
      if (other != null) return other;
    }
    clubNicknameAr = name;
    if (en.isNotEmpty) clubNicknameEn = en;
    logClubEvent(
      'board',
      'اسم النادي بقى $name',
      'Club name set to ${en.isNotEmpty ? en : name}',
    );
    notifyListeners();
    _persist();
    return null;
  }

  /// Sets the name the manager is shown by.
  String? renameManager(String name) {
    final trimmed = name.trim();
    final refusal = _nameRefusal(trimmed);
    if (refusal != null) return refusal;
    managerName = trimmed;
    logClubEvent(
      'manager',
      'المدير بقى $trimmed',
      'Manager set to $trimmed',
    );
    notifyListeners();
    _persist();
    return null;
  }

  int get stadiumCapacity => baseCapacity + capacityLevel * seatsPerLevel;

  bool get stadiumUnderConstruction =>
      capacityBuildDays > 0 || pitchBuildDays > 0 || trainingBuildDays > 0;

  /// Extra home performance from the pitch level: 2% per level (max 6%).
  double get pitchHomeBoost => pitchLevel * 0.02;

  /// Training quality multiplier from the training ground level.
  /// The training ground lifts development: +10%, +25%, +50% by level, the
  /// curve OSM publishes [S8].
  double get trainingQuality =>
      1 + Economy.trainingGroundBonus[trainingLevel.clamp(0, 3)];

  int levelOf(String kind) => switch (kind) {
    'capacity' => capacityLevel,
    'pitch' => pitchLevel,
    _ => trainingLevel,
  };

  int costOf(String kind) => switch (kind) {
    'capacity' => capacityCost[capacityLevel.clamp(0, 2)],
    'pitch' => pitchCost[pitchLevel.clamp(0, 2)],
    _ => trainingCost[trainingLevel.clamp(0, 2)],
  };

  int buildDaysOf(String kind) => kind == 'capacity' ? 2 : 1;

  bool canUpgrade(String kind) =>
      levelOf(kind) < 3 && !stadiumUnderConstruction && budget >= costOf(kind);

  String? startUpgrade(String kind) {
    if (levelOf(kind) >= 3) return 'MAX';
    if (stadiumUnderConstruction) return 'BUSY';
    final cost = costOf(kind);
    if (budget < cost) return 'MONEY';
    budget -= cost;
    final d = buildDaysOf(kind);
    switch (kind) {
      case 'capacity':
        capacityBuildDays = d;
      case 'pitch':
        pitchBuildDays = d;
      default:
        trainingBuildDays = d;
    }
    notifyListeners();
    _persist();
    return null;
  }

  /// One day passes with each round: finish whatever was being built.
  void _tickStadium() {
    if (capacityBuildDays > 0) {
      capacityBuildDays--;
      if (capacityBuildDays == 0) {
        capacityLevel++;
        Notifications.I.push(GameNotices.stadium('$capacityLevel'));
      }
    }
    if (pitchBuildDays > 0) {
      pitchBuildDays--;
      if (pitchBuildDays == 0) {
        pitchLevel++;
        Notifications.I.push(GameNotices.stadium('$pitchLevel'));
      }
    }
    if (trainingBuildDays > 0) {
      trainingBuildDays--;
      if (trainingBuildDays == 0) {
        trainingLevel++;
        Notifications.I.push(GameNotices.stadium('$trainingLevel'));
      }
    }
  }

  /// Ticket money for a home match: seats x price, with attendance driven by
  /// the league position. Stands under construction earn nothing (OSM rule).
  int homeMatchIncome() {
    if (capacityBuildDays > 0) return 0;
    final pos = club == null ? 10 : rankOf(club!.id);
    final posFactor = pos <= 0
        ? Economy.attendanceNoRank
        : (1.0 - (pos - 1) * Economy.attendancePositionStep).clamp(
            Economy.attendanceFactorMin,
            1.0,
          );
    final seats =
        (stadiumCapacity *
                (Economy.attendanceBase * posFactor + Economy.attendanceFloor))
            .round();
    return seats * ticketPrice;
  }

  GamePlan get gamePlan =>
      gamePlans.firstWhere((p) => p.id == plan, orElse: () => gamePlans[3]);

  int get tacklingIndex =>
      tacklingLevels.indexWhere((t) => t.id == tackling).clamp(0, 3);

  /// Referee for the next fixture, stable per fixture id.
  /// The referee of the round: the same man on every device, taken from the
  /// round number alone (قرار ٢٤ ديسمبر: الحكم مش ثابت على ٢).
  RefereeColour get referee =>
      refereeColours[(currentRound * 7) % refereeColours.length];

  bool get tackleSafe =>
      tacklingIndex <=
      refereeColours[refereeColours.indexOf(referee)].maxTackle;

  /// البريسِت الافتراضي للتكتيك (قرار محمد ٢٢ ديسمبر ٢٠٢٦): خطة وستايل جاهزين
  /// من غير أي ملء لاعبين. ده اللي الفريق بيلعب بيه لو المدير ما غيّرش حاجة،
  /// وزرار «رجّع للبريسِت» بيرجّع كل حاجة زي ما كانت.
  static const String presetPlan = 'passing';
  static const int presetPress = 50;
  static const int presetStyle = 50;
  static const int presetTempo = 50;
  static const String presetLineAttack = 'attack_only';
  static const String presetLineMid = 'stay';
  static const String presetLineDef = 'defend_deep';
  static const String presetMarking = 'zone';
  static const bool presetOffsideTrap = false;
  static const String presetTackling = 'normal';

  /// هل التكتيك لسه على البريسِت الافتراضي بالظبط؟
  bool get onDefaultTactic =>
      plan == presetPlan &&
      pressSlider == presetPress &&
      styleSlider == presetStyle &&
      tempoSlider == presetTempo &&
      lineAttack == presetLineAttack &&
      lineMid == presetLineMid &&
      lineDef == presetLineDef &&
      marking == presetMarking &&
      offsideTrap == presetOffsideTrap &&
      tackling == presetTackling;

  void resetTacticsToPreset() => _tactics(() {
        plan = presetPlan;
        pressSlider = presetPress;
        styleSlider = presetStyle;
        tempoSlider = presetTempo;
        lineAttack = presetLineAttack;
        lineMid = presetLineMid;
        lineDef = presetLineDef;
        marking = presetMarking;
        offsideTrap = presetOffsideTrap;
        tackling = presetTackling;
      });

  void setPlan(String v) => _tactics(() => plan = v);
  void setPressSlider(int v) => _tactics(() => pressSlider = v);
  void setStyleSlider(int v) => _tactics(() => styleSlider = v);
  void setTempoSlider(int v) => _tactics(() => tempoSlider = v);
  void setLineAttack(String v) => _tactics(() => lineAttack = v);
  void setLineMid(String v) => _tactics(() => lineMid = v);
  void setLineDef(String v) => _tactics(() => lineDef = v);
  void setMarking(String v) => _tactics(() => marking = v);
  void setOffsideTrap(bool v) => _tactics(() => offsideTrap = v);
  void setTackling(String v) => _tactics(() => tackling = v);

  void _tactics(VoidCallback change) {
    change();
    tactic = styleSlider >= 60
        ? 'attacking'
        : (styleSlider <= 40 ? 'defensive' : 'balanced');
    press = pressSlider >= 66 ? 'high' : (pressSlider <= 33 ? 'low' : 'mid');
    notifyListeners();
    _persist();
  }

  double get _planBonus => _planBonusOf(plan);

  double _planBonusOf(String which) {
    switch (which) {
      case 'shoot':
        return 1.8;
      case 'counter':
        return 2.5;
      case 'wings':
        return 2.1;
      case 'longball':
        return 1.0;
      default:
        return 2.2;
    }
  }

  List<Slot> get slots => formationFor(formationCode).slots;
  GamePlan get stylePlan => gamePlan;
  double get formationFit => planFitScore(plan, formationCode);

  final GameRepository gameRepo = GameRepository();
  List<Fixture> schedule = [];
  final Map<String, MatchResult> results = {};
  int currentRound = 1;
  String? lastPlayedDay;

  /// الوديات (قرار محمد ٢٢ ديسمبر ٢٠٢٦، ١١:٠٥): ودية واحدة في **الجولة** مع كل
  /// خصم — مش في اليوم. في جدول ٢١ فريق أقصى عدد ٢٠ ودية في الجولة، ومفيش
  /// سقف تاني غير الفلوس. سعر ثابت ١٠٬٠٠٠ لكل مباراة (رقم مبدئي)، بلا
  /// إصابات ولا كروت، والعائد بيقل مع كل ودية في نفس الجولة.
  static const int friendliesPerDay = 3; // مهجور: مفيش سقف يومي
  static const int friendlyPrice = 10000;
  String? friendliesDay;
  int friendliesToday = 0;
  /// سجل الوديات: 'اليوم|خصم|أهدافي|أهدافه'
  final List<String> friendlyLog = [];

  /// مفيش سقف يومي بقى: العدد مفتوح والفلوس هي الحد (قرار محمد ١١:٠٤).
  int get friendliesLeft => 1 << 20;

  /// عائد الودية المتناقص (قرار ٢٢ ديسمبر ١١:٠٧): −٢٠٪ مع كل ودية في نفس
  /// الجولة، وأرضية ٣٠٪ من الأصل بعد كده مفيش نزول.
  double get friendlyReturnFactor {
    final n = friendliesThisRound;
    var f = 1.0;
    for (var i = 0; i < n; i++) {
      f *= 0.8;
    }
    return f < 0.3 ? 0.3 : f;
  }

  /// سعر المعسكر بعملتنا (قرار ٢٢ ديسمبر ١١:٠٧): ٥٠ ألف وبعدها بيتضاعف
  /// كل استخدام: ٥٠ / ١٠٠ / ٢٠٠ / ٤٠٠ / ٨٠٠ / ١٫٦ مليون.
  static const List<int> campPrices = [
    50000,
    100000,
    200000,
    400000,
    800000,
    1600000,
  ];

  int get campPriceNow =>
      campPrices[campUsed.clamp(0, campPrices.length - 1)];

  /// عدد الوديات اللي اتلعبت في الجولة الحالية (للعائد المتناقص).
  int get friendliesThisRound => friendlyLog
      .where((e) => e.split('|').first == 'r$currentRound')
      .length;

  /// ودية واحدة بس مع كل خصم في الجولة (قرار ٢٢ ديسمبر ١١:٠٥).
  bool friendlyPlayedToday(int clubId) => friendlyLog.any(
      (e) => e.split('|')[0] == 'r$currentRound' && e.split('|')[1] == '$clubId');

  /// أندية مستبعدة من خصوم الودية: اللي مفعّل حماية (خصوصية التشكيلة) أو في
  /// معسكر للجولة دي. بتتقرا من السيرفر (`protection_round` / `camp_round`)
  /// وبتتملا من برة؛ الأندية اللي مالهاش مدير مالهاش الحقول دي.
  final Set<int> friendlyBlockedClubIds = {};

  /// الخصوم المتاحين: أندية الدوري ما عدا نادي المدير وخصم الجولة والمحمي والمعسكر.
  List<Club> get friendlyOpponents {
    final me = club?.id;
    final foe = myFixture;
    final skip = <int>{
      if (me != null) me,
      if (foe != null) ...[foe.homeId, foe.awayId],
      ...friendlyBlockedClubIds,
    };
    final list = clubs.where((c) => !skip.contains(c.id)).toList()
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    return list;
  }

  /// مين بياخد تطوير الودية (نص محمد ٢٢ ديسمبر ١١:٠٧): «التقييم بيروح لخمس
  /// أو ست لعيبة من اللي هم أحسن لعيبة أدوا في المباراة مش لكل اللعيبة».
  /// يعني أفضل ٥ بتقييم المباراة من اللي لعبوا، والباقي صفر.
  static const int friendlyDevelopCount = 5;

  /// +١ نقطة تقييم لكل لاعب من أحسن ٥، مضروبة في العائد المتناقص
  /// (قرار ٢٢ ديسمبر ١١:٠٨)، وسقف تقييم اللاعب ٩٩.
  static const double friendlyRatingGain = 1;

  /// أحسن [count] لاعب بتقييم المباراة من اللي لعبوا فعلًا.
  List<String> friendlyDevelopTargets(MatchResult res, {int? count}) {
    final played = res.ratings.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final n = count ?? friendlyDevelopCount;
    return [for (final e in played.take(n)) e.key];
  }

  /// ودية بضغطة: بتحسب بنفس محرك الماتش، بلا مخاطر — مفيش إصابات ولا كروت
  /// ولا تأثير على الجدول أو النقاط.
  MatchResult? playFriendly(int opponentId) {
    final c = club;
    if (c == null) return null;
    if (friendlyPlayedToday(opponentId)) return null;
    if (budget < friendlyPrice) return null; // التمن ثابت لكل مباراة
    budget -= friendlyPrice;
    final res = simulateRound(
      roundInputFor([Fixture(0, c.id, opponentId)], roundNo: 0),
    ).first;
    if (friendliesDay != todayKey) {
      friendliesDay = todayKey;
      friendliesToday = 0;
    }
    friendliesToday++;
    friendlyLog.insert(
      0,
      'r$currentRound|$opponentId|${res.homeId == c.id ? res.homeGoals : res.awayGoals}|'
      '${res.homeId == c.id ? res.awayGoals : res.homeGoals}',
    );
    logClubEvent(
      'match',
      'ودية: ${res.homeId == c.id ? res.homeGoals : res.awayGoals}-'
          '${res.homeId == c.id ? res.awayGoals : res.homeGoals}',
      'Friendly: ${res.homeId == c.id ? res.homeGoals : res.awayGoals}-'
          '${res.homeId == c.id ? res.awayGoals : res.homeGoals}',
    );
    // تطوير الودية: أحسن ٥ لاعبين بتقييم المباراة ياخدوا +١ × العائد المتناقص.
    final gain = friendlyRatingGain * friendlyReturnFactor;
    for (final id in friendlyDevelopTargets(res)) {
      final next = (friendlyGain[id] ?? 0) + gain;
      friendlyGain[id] = next;
    }
    notifyListeners();
    _persist();
    return res;
  }
  int lastTickDayNo = 0;
  int lastOfficialRound = 0;
  DateTime? seasonStart; // day 1 of the season (first preparation day)

  static const int kickoffHour = 21;

  /// The days of preparation before the very first round, counted from the
  /// moment the first manager takes a club (محمد, 22 December 2026). Later
  /// seasons start straight away: only the first one needs preparing.
  static const int prepDays = 3;

  /// Preparation only applies to the first season.
  /// Every season opens with the three preparation days, not just the first
  /// one: Mohamed, 22 December 2026 — ٣ أيام إعداد في بداية كل موسم.
  int get currentPrepDays => prepDays;

  /// The Egyptian Premier League shape the owner locked on 25 December 2026:
  /// one single round of 19 rounds for the 20 clubs, then the table splits
  /// into a championship group (1-7) and a relegation group (8-20), and each
  /// group plays home and away inside itself — 14 rounds for the top seven,
  /// 26 for the other thirteen. 45 rounds, 388 matches.
  static const int phaseOneRounds = 19;
  static const int championshipSize = 7;
  static const int leagueRounds = 45; // 19 + 26, the longest path

  int get maxRoundNo => schedule.isEmpty
      ? leagueRounds
      : schedule.map((f) => f.round).reduce(max);

  /// A cup round lands after every nine league rounds: the preliminary round
  /// after round 9, the round of sixteen after 18, the quarter-final after 27,
  /// the semi-final after 36. Each round owns three days — first leg, a rest
  /// day, the second leg — and a cup day carries no league round. The final
  /// comes after the last league round and the super cup closes the season.
  static const List<int> cupBlockAfterRounds = [9, 18, 27, 36];
  static const List<int> cupLegDays = [
    10, 11, 12, // preliminary round
    22, 23, 24, // round of sixteen
    34, 35, 36, // quarter-final
    46, 47, 48, // semi-final
  ];
  /// The day a cup round is played out: the second leg.
  static const List<int> cupRoundDueDays = [12, 24, 36, 48];
  static const int cupFinalDay = 58;
  static const List<int> cupDays = [
    10, 11, 12, 22, 23, 24, 34, 35, 36, 46, 47, 48, 58,
  ];
  static const int superCupDay = 59;
  static const int seasonDays = 59;

  /// League rounds run on the days no cup day owns, so a cup block pushes the
  /// league three days later: round 1 is day 1, round 10 is day 13, and round
  /// 45 is day 57.
  int dayOfRound(int round) {
    var day = round;
    for (final r in cupBlockAfterRounds) {
      if (round > r) day += 3;
    }
    return day;
  }

  /// 1 on the first day of the season, counting real calendar days.
  int get seasonDay {
    final s = seasonStart;
    if (s == null) return 1;
    final start = DateTime(s.year, s.month, s.day);
    final now = appNow();
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(start).inDays + 1;
  }

  bool isCupDay(int day) => cupDays.contains(day);

  DateTime dayStart(int day) {
    final s = seasonStart ?? appNow();
    return DateTime(
      s.year,
      s.month,
      s.day,
      kickoffHour,
    ).add(Duration(days: currentPrepDays + day - 1));
  }

  DateTime kickoffFor(int round) => dayStart(dayOfRound(round));

  /// The whole season as days: what happens on each one.
  List<(int day, String ar, String en)> get calendarDays {
    final out = <(int, String, String)>[];
    const en = [
      'Preliminary round',
      'Round of 16',
      'Quarter-final',
      'Semi-final',
    ];
    final byDay = <int, int>{
      for (var round = 1; round <= leagueRounds; round++) dayOfRound(round): round,
    };
    // the season proper is [seasonDays] days; the preparation days sit before
    // it, so the calendar runs prepDays + seasonDays long
    for (var i = 1; i <= prepDays + seasonDays; i++) {
      if (i <= prepDays) {
        out.add((i, 'إعداد', 'Pre-season'));
        continue;
      }
      final d = i - prepDays;
      if (d == superCupDay) {
        out.add((d, 'السوبر المصري', 'Egyptian Super Cup'));
        continue;
      }
      if (d == cupFinalDay) {
        out.add((d, 'كأس مصر · النهائي', 'Egypt Cup · Final'));
        continue;
      }
      final leg = cupLegDays.indexOf(d);
      if (leg >= 0) {
        // three days a round: first leg, a rest day, the second leg
        final round = leg ~/ 3;
        final step = leg % 3;
        if (step == 1) {
          out.add((d, 'كأس مصر · راحة', 'Egypt Cup · Rest day'));
          continue;
        }
        final second = step == 2;
        out.add((
          d,
          'كأس مصر · ${_cupRoundNames[round]}${second ? ' (الإياب)' : ' (الذهاب)'}',
          'Egypt Cup · ${en[round]} (${second ? '2nd leg' : '1st leg'})',
        ));
        continue;
      }
      final r = byDay[d] ?? 0;
      if (r >= 1 && r <= leagueRounds) {
        if (r <= phaseOneRounds) {
          out.add((d, 'الجولة $r', 'Round $r'));
        } else if (r <= phaseOneRounds + championshipSize) {
          out.add((
            d,
            'الجولة $r · المرحلة التانية',
            'Round $r · Second phase',
          ));
        } else {
          out.add((
            d,
            'الجولة $r · المجموعة الثانية',
            'Round $r · Group two',
          ));
        }
      } else {
        out.add((d, 'راحة', 'Rest day'));
      }
    }
    return out;
  }

  /// True while the season is still in its preparation days.
  bool get inPrep => results.isEmpty && currentRound == 1 && !matchDue;


  /// Whole days left until round 1 kicks off (0 once the match is due).
  int get prepDaysLeft {
    final now = appNow();
    final k = nextKickoff;
    final days = DateTime(
      k.year,
      k.month,
      k.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    return days < 0 ? 0 : days;
  }

  DateTime get nextKickoff => kickoffFor(currentRound);

  bool get matchDue => !appNow().isBefore(nextKickoff);

  Duration get untilKickoff => nextKickoff.difference(appNow());

  bool get matchPlayed {
    final f = myFixture;
    return f != null && results.containsKey(f.id);
  }

  bool get seasonOver {
    final c = club;
    if (c == null || schedule.isEmpty) return false;
    final mine = schedule
        .where((f) => f.homeId == c.id || f.awayId == c.id)
        .toList();
    return mine.isNotEmpty && mine.every((f) => results.containsKey(f.id));
  }

  /// Starts the next season with the same club, squad and money.
  ///
  /// No promotion and no relegation: that is the owner's decision (18 Dec,
  /// 8:14 PM, "it was never ours"). The same twenty-one clubs start the new
  /// season; what changes is the calendar, the results and the money.
  void _rollSeasonOver() {
    final base = league?.clubs;
    if (base == null || base.isEmpty || schedule.isEmpty) return;
    // The season that just ended pays out: the title, and the board's target.
    var bonus = 0;
    final mine = club?.id;
    if (mine != null) {
      bonus = seasonBonus(
        myId: mine,
        championId: table.isNotEmpty ? table.first.clubId : -1,
        myPosition: table.indexWhere((r) => r.clubId == mine) + 1,
        target: seasonGoalFor(mine).target,
      );
    }
    lastSeasonBonus = bonus;
    if (bonus > 0) budget += bonus;
    seasonNumber += 1;
    _seasonClubs = List<Club>.from(base);
  }

  /// Screenshot helper: play the whole season out and roll it over, so the
  /// new club list can be seen without waiting fifty-six days.
  void demoRollSeason() {
    if (firebaseReady) return;
    if (schedule.isEmpty) return;
    for (var i = 0; i < leagueRounds + 2; i++) {
      _maybeSplit();
      _simulateRound();
      if (currentRound < maxRoundNo) currentRound++;
    }
    _syncCup();
    startNewSeason();
    notifyListeners();
  }

  void startNewSeason() {
    lastOfficialRound = 0;
    protectionUsed = 0;
    campUsed = 0;
    protectionRound = null;
    campRound = null;
    // No promotion and no relegation: the same clubs start again (owner's
    // decision, 18 Dec, D150). The season that ended only pays its bonuses.
    _rollSeasonOver();
    results.clear();
    playerGoals.clear();
    playerAssists.clear();
    playerApps.clear();
    playerYellows.clear();
    playerReds.clear();
    fitness.clear();
    morale.clear();
    injuryDays.clear();
    yellows.clear();
    banDays.clear();
    seasonIncome = 0;
    seasonWages = 0;
    seasonSponsor = 0;
    lastMatchIncome = 0;
    currentRound = 1;
    lastPlayedDay = null;
    seasonStart = appNow();
    lastTickDayNo = 0;
    cupTies.clear();
    cupChampionId = null;
    cupRound = 0;
    _buildCup();
    _buildSchedule();
    ensureMarket();
    notifyListeners();
    _persist();
  }

  /// Plays the round that is due right now. One round per day at most, and
  /// rounds missed while the app was closed are never caught up in a burst:
  /// the season never jumps ahead of the manager.
  /// One calendar day passes: training, building work and the transfer market
  /// move on every day from the day the manager signs, match or no match.
  void _tickDays() {
    final d = seasonDay;
    if (d == lastTickDayNo) return;
    // One tick per calendar day that really passed. lastTickDayNo is saved
    // with the game, so a relaunch on the same day never ticks again — before
    // this, every launch replayed the whole season's days and gave the market
    // a sale roll for each one.
    final from = d > lastTickDayNo ? lastTickDayNo + 1 : d;
    final n = (d - from + 1).clamp(1, 14);
    lastTickDayNo = d;
    for (var i = 0; i < n; i++) {
      _tickStadium();
      _tickMarket();
      _applyTraining();
      _tickAiClubs();
    }
  }

  Timer? _clock;

  /// The game moves on its own. Every half minute the app checks whether the
  /// day changed or the round is due and plays it — one round a day, no
  /// catch-up: days missed while the app was closed never replay in a burst.
  void startClock() {
    if (_clock != null) return;
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => _tickClock());
    _tickClock();
  }

  Future<void> _tickClock() async {
    if (schedule.isEmpty || club == null) return;
    await checkScouted();
    if (firebaseReady) {
      await syncServerRound();
    } else {
      syncToNow();
    }
  }

  bool _readingServerRound = false;

  /// Only complete server rounds can move the shared league forward.
  Future<void> syncServerRound() async {
    if (_readingServerRound ||
        !matchDue ||
        currentRound <= lastOfficialRound ||
        lastPlayedDay == todayKey)
      return;
    final round = currentRound;
    final start = seasonStart;
    final clubId = club?.id;
    final fixtures = roundFixtures.toList();
    if (fixtures.isEmpty || clubId == null) return;
    _readingServerRound = true;
    try {
      final official = await ledger.readRound(seasonId, round, fixtures);
      if (round != currentRound || start != seasonStart || clubId != club?.id)
        return;
      if (official == null ||
          official.length != fixtures.length ||
          fixtures.any((f) => !official.containsKey(f.id))) {
        roundAwaitingFirstOpen = true;
        notifyListeners();
        return;
      }
      results.addAll(official);
      lastOfficialRound = round;
      roundAwaitingFirstOpen = false;
      final mine = myFixture;
      matchWatched = mine == null;
      lastPlayedDay = todayKey;
      _maybeSplit();
      if (currentRound < maxRoundNo) currentRound++;
      notifyListeners();
      await _persist();
      await applyServerCupSettlements();
      await syncServerMarket();
    } catch (_) {
      if (round == currentRound && start == seasonStart && clubId == club?.id) {
        roundAwaitingFirstOpen = true;
        notifyListeners();
      }
    } finally {
      _readingServerRound = false;
    }
  }

  /// Tells the manager, inside the app, when another manager sent an analyst
  /// at him this round. One notice per round.
  Future<void> checkScouted() async {
    if (!firebaseReady) return;
    final me = uidOrEmpty;
    if (me.isEmpty) return;
    final scouts = await Scouting.I.scoutsAgainst(me, currentRound);
    if (scouts.isEmpty) return;
    Notifications.I.push(GameNotices.scoutedBy('$currentRound'));
  }

  void stopClock() {
    _clock?.cancel();
    _clock = null;
  }

  int syncToNow() {
    if (resigned) return 0; // he left: the league is not his to play
    if (firebaseReady)
      return 0; // Local simulation is for the demo and tests only.
    if (schedule.isEmpty) return 0;
    if (seasonStart == null) seasonStart = appNow();
    _tickDays();
    _maybeSplit();
    if (!matchDue) return 0;
    if (lastPlayedDay == todayKey) return 0;
    // قرار محمد (٢٢ ديسمبر ٢٠٢٦، ١١:٠٢): الجولة بتتحسب بالتشكيلة اللي موجودة
    // والناقص بيضعّف الفريق. مفيش ملء ومفيش وقف للدوري عشان مدير ما ظبطش.
    if (!lineupComplete) {
      Notifications.I.push(GameNotices.missingPlayers(11 - startingXI.length));
    }
    final due = myFixture;
    if (due != null) {
      final other = clubById(due.homeId == club?.id ? due.awayId : due.homeId);
      if (other != null) {
        Notifications.I.push(GameNotices.kickoff(other.ar, other.en));
      }
    }
    _simulateRound();
    // جولات متصلة على القمة (مهمة «قمة الجدول» ٣ متصلة — قرار ٢٢ ديسمبر).
    final meNow = club;
    if (meNow != null) {
      topStreak = rankOf(meNow.id) == 1 ? topStreak + 1 : 0;
      // سجل البورد: بيتسجل بس لما تقييم الإدارة يتغير.
      final report = boardReport(
        rank: rankOf(meNow.id),
        points: table
            .where((r) => r.clubId == meNow.id)
            .fold<int>(0, (a, r) => a + r.points),
        roundsPlayed: currentRound,
        cupRound: cupRound,
        budget: budget,
      );
      if (_lastBoardScore != report.score) {
        _lastBoardScore = report.score;
        logClubEvent(
          'board',
          'البورد: ${report.met} من ${report.objectives.length} أهداف · ${report.score}%',
          'Board: ${report.met} of ${report.objectives.length} goals · ${report.score}%',
        );
      }
    }
    // Where the round left this club in the table. Only a real move is worth
    // a line: the same place twice says nothing. It is worked out here, after
    // the round, so a round the club rests in still counts.
    if (meNow != null) {
      final rows = table;
      final position = rows.indexWhere((row) => row.clubId == meNow.id) + 1;
      if (position > 0) {
        if (lastPosition > 0 && position != lastPosition) {
          logClubEvent(
            'standings',
            'الترتيب: $position من ${rows.length}',
            'Table: $position of ${rows.length}',
          );
        }
        lastPosition = position;
      }
    }
    _maybeSplit();
    matchWatched = false;
    if (currentRound < maxRoundNo) currentRound++;
    _syncCup();
    notifyListeners();
    _persist();
    return 1;
  }

  bool saving = false;
  String? saveError;

  StreamSubscription<User?>? _authSub;

  List<Club> get clubs => _seasonClubs ?? league?.clubs ?? const <Club>[];

  /// Reads the division below once, from the bundled data.
  Future<void> loadDivisionBelow() async {
    if (divisionBelow.isNotEmpty) return;
    try {
      final raw = await rootBundle.loadString(
        'assets/data/second_division.json',
      );
      final d = LeagueData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      divisionBelow = d.clubs;
    } catch (_) {
      divisionBelow = const [];
    }
  }

  Club? anyClubById(int id) {
    for (final c in clubs) {
      if (c.id == id) return c;
    }
    for (final c in divisionBelow) {
      if (c.id == id) return c;
    }
    for (final c in cupExtras) {
      if (c.id == id) return c;
    }
    return null;
  }

  Club? clubById(int id) {
    for (final c in clubs) {
      if (c.id == id) return c;
    }
    for (final c in cupExtras) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The Egyptian Premier League split: after the single round (19 rounds for
  /// the 20 clubs) the table breaks into a championship group (1-7)
  /// and a relegation group (8-20). Each group then plays a single round inside
  /// itself — seven rounds for the top seven, thirteen for the other fourteen —
  /// and the points from the first phase carry into the group table.
  void _buildSplit() {
    if (splitDone) return;
    final t = phaseOneTable;
    if (t.length < phaseOneRounds) return;
    champGroup = t.take(championshipSize).map((r) => r.clubId).toList();
    relGroup = t.skip(championshipSize).map((r) => r.clubId).toList();
    // home and away inside the group: the reversed fixtures follow the first
    // set, so the top seven play 14 rounds and the other thirteen 26
    void addGroup(List<int> ids, int seed) {
      final first = generateSchedule(ids, seed: seed);
      final rounds = first.map((f) => f.round).reduce(max);
      for (final f in first) {
        schedule.add(Fixture(f.round + phaseOneRounds, f.homeId, f.awayId));
      }
      for (final f in first) {
        schedule.add(Fixture(
            f.round + rounds + phaseOneRounds, f.awayId, f.homeId));
      }
    }

    addGroup(champGroup, 707070);
    addGroup(relGroup, 808080);
    schedule.sort((a, b) => a.round.compareTo(b.round));
  }

  bool get splitDone => schedule.any((f) => f.round > phaseOneRounds);

  List<int> champGroup = [];
  List<int> relGroup = [];

  /// Builds the group fixtures the moment the last round of the single round
  /// is in the books. Safe to call at any time: it does nothing twice, and it
  /// rebuilds the split after the app is reopened mid-season.
  void _maybeSplit() {
    if (splitDone) return;
    if (schedule.isEmpty) return;
    final last = schedule.where((f) => f.round == phaseOneRounds).toList();
    if (last.isEmpty) return;
    if (last.any((f) => !results.containsKey(f.id))) return;
    _buildSplit();
  }

  /// The table as it stood when the league split, from the first phase only.
  List<LeagueRow> get phaseOneTable {
    final res = <MatchResult>[];
    for (final f in schedule) {
      if (f.round > phaseOneRounds) continue;
      final m = results[f.id];
      if (m != null) res.add(m);
    }
    return buildTable(clubs.map((c) => c.id).toList(), res);
  }

  /// One group's table: only matches played inside the group count, so the
  /// points from the first phase against fellow group clubs carry over and the
  /// head-to-head tiebreak stays inside the group.
  List<LeagueRow> groupTable(List<int> ids) =>
      buildTable(ids, results.values.toList(), carryOutside: true);

  void _buildSchedule() {
    if (clubs.isEmpty) return;
    champGroup = [];
    relGroup = [];
    schedule = generateSchedule(clubs.map((c) => c.id).toList());
  }

  /// The manager always plays the opening round. With an odd number of clubs
  /// every side rests exactly one round, so the rest day cannot be swapped
  /// with another one: the whole calendar shifts by a round and his bye falls
  /// at the end of the season instead of the opening day.
  void _putMyClubInRoundOne() {
    final c = club;
    if (c == null || schedule.isEmpty) return;
    bool plays(int round) => schedule.any(
      (f) => f.round == round && (f.homeId == c.id || f.awayId == c.id),
    );
    if (plays(1)) return;
    final maxRound = schedule
        .map((f) => f.round)
        .reduce((a, b) => a > b ? a : b);
    for (var i = 0; i < schedule.length; i++) {
      final f = schedule[i];
      final r = f.round == 1 ? maxRound : f.round - 1;
      schedule[i] = Fixture(r, f.homeId, f.awayId);
    }
  }

  List<Fixture> get roundFixtures {
    _maybeSplit();
    return schedule.where((f) => f.round == currentRound).toList();
  }

  Fixture? get myFixture {
    final c = club;
    if (c == null) return null;
    for (final f in roundFixtures) {
      if (f.homeId == c.id || f.awayId == c.id) return f;
    }
    return null;
  }

  bool get playedToday {
    final today = appNow();
    final key =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return lastPlayedDay == key;
  }

  String get todayKey {
    final t = appNow();
    return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  }

  MatchResult? resultFor(Fixture f) => results[f.id];

  /// How many men each line holds in a shape (the keeper counts with the
  /// back line), so the screen can preview a shape before it is chosen.
  ({int def, int mid, int att}) shapeCounts(String code) {
    final f = formations.where((x) => x.code == code).toList();
    if (f.isEmpty) return (def: 4, mid: 4, att: 2);
    var def = 0, mid = 0, att = 0;
    for (final slot in f.first.slots) {
      switch (slot.group) {
        case 'GK':
        case 'DEF':
          def++;
        case 'MID':
          mid++;
        default:
          att++;
      }
    }
    return (def: def, mid: mid, att: att);
  }

  /// The three lines on their own, from the eleven on the pitch: the keeper
  /// counts with the back line. The formation moves them (more men in a line
  /// makes that line stronger and leaves less elsewhere) and the line
  /// instructions lean them forward or back.
  /// A club without a manager still plays a shape: one per club, the same all
  /// season, so the other clubs' lines never follow the manager's formation.
  String _aiShape(Club c) =>
      const ['4-4-2', '4-3-3', '3-5-2'][c.id.abs() % 3];

  ({double def, double mid, double att}) lineStrengthsFor(
    Club c, {
    required bool human,
    String? shape,
  }) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    if (xi.isEmpty) {
      final r = c.rating ?? 50;
      return (def: r, mid: r, att: r);
    }
    double avg(Iterable<Player> ps) => ps.isEmpty
        ? (c.rating ?? 50)
        : ps.map(effectiveRating).reduce((a, b) => a + b) / ps.length;
    final def = xi.where((p) => p.grp == 'DEF' || p.grp == 'GK').toList();
    final mid = xi.where((p) => p.grp == 'MID').toList();
    final att = xi.where((p) => p.grp == 'FWD').toList();
    // the formation: every man above the shape's base adds to his line
    // Each club keeps a shape of its own: the manager's shape is his alone,
    // it never leaks into the other clubs' lines (باج اتصلح ٢٤ ديسمبر).
    final shapeCount = shapeCounts(shape ?? (human ? formationCode : _aiShape(c)));
    final defBonus = (shapeCount.def - 4) * 0.8;
    final midBonus = (shapeCount.mid - 4) * 0.8;
    final attBonus = (shapeCount.att - 2) * 1.0;
    // the line instructions
    final attOrder = human ? lineAttack : 'attack_only';
    final midOrder = human ? lineMid : 'stay';
    final defOrder = human ? lineDef : 'defend_deep';
    final attLean = switch (attOrder) {
      'attack_only' => 3.0,
      'support_mid' => 0.8,
      _ => -2.5,
    };
    final midLean = switch (midOrder) {
      'push' => 2.5,
      'protect' => -2.0,
      _ => 0.0,
    };
    final defLean = switch (defOrder) {
      'defend_deep' => 2.5,
      'attacking_fb' => -2.5,
      _ => 0.8,
    };
    return (
      def: avg(def) + defBonus + defLean,
      mid: avg(mid) + midBonus + midLean,
      att: avg(att) + attBonus + attLean,
    );
  }

  /// The three lines of any club, for the analyst screen: the club the game
  /// runs is read from its best eleven, mine from the eleven I picked.
  ({String name, double value}) weakestLineOf(Club c, {required bool human}) {
    final l = lineStrengthsFor(c, human: human);
    final lines = [
      (name: 'DEF', value: l.def),
      (name: 'MID', value: l.mid),
      (name: 'ATT', value: l.att),
    ]..sort((a, b) => a.value.compareTo(b.value));
    return lines.first;
  }

  List<Player> strongestOf(Club c, {int n = 3}) {
    final ps = [...c.players]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    return ps.take(n).toList();
  }

  /// How many in the squad sit far below the first eleven: the bench is the
  /// weakness a manager can see without guessing.
  int depthGapOf(Club c) {
    final xi = c.byRating.take(11).toList();
    if (xi.isEmpty) return 0;
    final bar = xi.map(effectiveRating).reduce((a, b) => a + b) / xi.length - 5;
    return c.players.where((p) => effectiveRating(p) < bar).length;
  }

  TeamSetup setupFor(Club c, {required bool human}) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    var avg = 0.0;
    if (xi.isNotEmpty) {
      avg = xi.map(effectiveRating).reduce((a, b) => a + b) / xi.length;
    }
    final lines = lineStrengthsFor(c, human: human);
    return TeamSetup(
      clubId: c.id,
      nameAr: c.ar,
      nameEn: c.en,
      squadRating: c.rating ?? 50,
      // تشكيلة فاضية = تقييم 0 (قرار محمد ٢٢ ديسمبر: الناقص بيضعّف الفريق).
      // الأندية اللي مالهاش مدير بتاخد تقييم النادي.
      xiRating: (avg == 0 ? (human ? 0.0 : (c.rating ?? 50).toDouble()) : avg) *
          (human && campActive ? 1 + Scouting.campBonus : 1) *
          (human && protectionActive ? 1 + Scouting.protectionBonus : 1),
      defRating: lines.def,
      midRating: lines.mid,
      attRating: lines.att,
      tactic: human ? tactic : _aiTactic(c),
      press: human ? press : _aiPress(c),
      styleBonus: human ? _humanBonus : _aiStyleBonus(c),
      tackling: human ? tacklingIndex : aiTactics(c).tackling,
      human: human,
      positionPenalty:
          human ? lineupPenalty : _aiPositionPenalty(c, _aiShape(c)),
      attackBonus: human ? _attackFromSliders : _aiAttackBonus(c),
      defenceBonus: human ? _defenceFromSliders : _aiDefenceBonus(c),
      offsideTrap: human ? offsideTrap : aiTactics(c).offsideTrap,
      manMarking: human ? marking == 'man' : aiTactics(c).marking == 'man',
      defCount: shapeCounts(human ? formationCode : _aiShape(c)).def,
      midCount: shapeCounts(human ? formationCode : _aiShape(c)).mid,
      attCount: shapeCounts(human ? formationCode : _aiShape(c)).att,
      plan: human ? plan : _aiPlanFor(c),
    );
  }

  /// The sliders are not linear: 50 is neutral, and every step away gives to
  /// one end and takes from the other (قرار ٢٤ ديسمبر).
  double get _sliderPush => _pushFor(styleSlider, tempoSlider);

  /// One slider scale for both sides: 50 is neutral, and every step away gives
  /// to one end and takes from the other.
  double _pushFor(int style, int tempo) {
    final s = (style - 50) / 50.0; // -1 .. +1
    final t = (tempo - 50) / 50.0;
    return s * s.sign + t * 0.4 * t.sign;
  }

  double get _attackFromSliders => (_sliderPush * 4.0).clamp(-5.0, 5.0);
  double get _defenceFromSliders => (-_sliderPush * 3.2).clamp(-4.0, 4.0);

  /// What the bot's own sliders are worth, on the same scale as the manager's.
  double _aiAttackBonus(Club c) {
    final t = aiTactics(c);
    return (_pushFor(t.styleSlider, t.tempoSlider) * 4.0).clamp(-5.0, 5.0);
  }

  double _aiDefenceBonus(Club c) {
    final t = aiTactics(c);
    return (-_pushFor(t.styleSlider, t.tempoSlider) * 3.2).clamp(-4.0, 4.0);
  }

  /// The bot's eleven is picked the same way the manager's is, so a bot that
  /// puts a man out of place pays exactly what the manager pays.
  double _aiPositionPenalty(Club c, String shape) {
    final shapeSlots = formationFor(shape).slots;
    final used = <String>{};
    var total = 0.0;
    for (final slot in shapeSlots) {
      final pool =
          c.ofGroup(slot.group).where((p) => !used.contains(p.id)).toList();
      if (pool.isEmpty) continue;
      pool.sort((a, b) => _roleScore(slot, b).compareTo(_roleScore(slot, a)));
      used.add(pool.first.id);
      total += slotPenalty(slot, pool.first);
    }
    return total;
  }

  double get _humanBonus {
    var b = _planBonus;
    b += offsideTrap ? 1.0 : 0;
    b += marking == 'man' ? 0.8 : 0.0;
    // مستويات التدخل (قرار ٢٢ ديسمبر): ٠ = +٠٫٢، ١ = ٠، ٢ = −٠٫٢، ٣ = −٠٫٥.
    b += switch (tacklingIndex) {
      0 => 1.0,
      1 => 0.0,
      2 => -0.8,
      _ => -2.0,
    };
    b += _specialistBonus;
    final g = gamePlan.goodFormations;
    if (g.contains(formationCode)) b += 1.5;
    return b;
  }

  /// The same style bonus for anybody: the plan in hand, whether the shape
  /// suits it, and the two risk choices. The manager's eleven and the bot's
  /// eleven are scored by one function, so neither side gets a private rule
  /// (محمد، ٢٨ ديسمبر ٢٠٢٦: «ده مش ليا أنا بس، ده لأي مستخدم»).
  double styleBonusFor({
    required String plan,
    required String shape,
    required int tackling,
    required bool manMarking,
    required bool offsideTrap,
    double specialists = 0,
  }) {
    var b = _planBonusOf(plan);
    b += offsideTrap ? 1.0 : 0;
    b += manMarking ? 0.8 : 0.0;
    b += switch (tackling) {
      0 => 1.0,
      1 => 0.0,
      2 => -0.8,
      _ => -2.0,
    };
    b += specialists;
    if (gamePlanFor(plan).goodFormations.contains(shape)) b += 1.5;
    return b;
  }

  double _aiStyleBonus(Club c) {
    final t = aiTactics(c);
    return styleBonusFor(
      plan: t.plan,
      shape: t.shape,
      tackling: t.tackling,
      manMarking: t.marking == 'man',
      offsideTrap: t.offsideTrap,
    );
  }

  /// What the bot does with the same controls: everything comes from the club
  /// it manages, so a strong club presses and attacks and a weak one sits —
  /// the bot is capable of the whole toolkit, it just picks with its own
  /// strength (محمد، ٢٨ ديسمبر ٢٠٢٦).
  ({
    String plan,
    String shape,
    String tactic,
    String press,
    int styleSlider,
    int tempoSlider,
    int tackling,
    String marking,
    bool offsideTrap,
  }) aiTactics(Club c) {
    final r = (c.rating ?? 50).toDouble();
    final style = r >= 62 ? 68 : (r <= 52 ? 36 : 52);
    final tempo = r >= 60 ? 62 : (r <= 52 ? 42 : 50);
    return (
      plan: _aiPlanFor(c),
      shape: _aiShape(c),
      tactic: _aiTactic(c),
      press: _aiPress(c),
      styleSlider: style,
      tempoSlider: tempo,
      tackling: r >= 62 ? 2 : (r <= 52 ? 0 : 1),
      marking: r >= 58 ? 'man' : 'zone',
      offsideTrap: r >= 56,
    );
  }


  String _aiPlanFor(Club c) {
    final r = c.rating ?? 50;
    if (r >= 62) return 'wings';
    if (r <= 52) return 'counter';
    return 'passing';
  }

  String _aiTactic(Club c) {
    final r = c.rating ?? 50;
    if (r >= 62) return 'attacking';
    if (r <= 52) return 'defensive';
    return 'balanced';
  }

  String _aiPress(Club c) {
    final r = c.rating ?? 50;
    if (r >= 60) return 'high';
    if (r <= 50) return 'low';
    return 'mid';
  }

  /// 0 = fresh legs, 1 = empty tank. Feeds the extra-time rating penalty.
  double fatigueOf(Club c, {required bool human}) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    if (xi.isEmpty) return 0;
    final f =
        xi.map((p) => fitnessPct(p.id)).reduce((a, b) => a + b) / xi.length;
    return ((100 - f) / 100).clamp(0.0, 1.0);
  }

  /// 0..1, used by the shootout so a low-morale squad misses more.
  double moraleOf11(Club c, {required bool human}) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    if (xi.isEmpty) return 0.7;
    final m =
        xi.map((p) => moralePct(p.id)).reduce((a, b) => a + b) / xi.length;
    return (m / 100).clamp(0.0, 1.0);
  }

  List<PlayerPick> picksFor(Club c, {required bool human}) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    return xi
        .map(
          (p) =>
              PlayerPick(p.id, p.ar, p.en, p.grp, effectiveRating(p).round()),
        )
        .toList();
  }

  /// Turns the round's fixtures into the pure input the engine takes: every
  /// club's saved setup, squad, bench and pitch advantage. Nothing about the
  /// device, the clock or the screen goes in.
  RoundInput roundInputFor(List<Fixture> fixtures, {required int roundNo}) {
    final inClubs = <int, ClubRoundInput>{};
    final pitch = pitchHomeBoost;
    final meId = club?.id;
    for (final f in fixtures) {
      for (final id in [f.homeId, f.awayId]) {
        if (inClubs.containsKey(id)) continue;
        final c = clubById(id);
        if (c == null) continue;
        final human = meId == id;
        inClubs[id] = ClubRoundInput(
          clubId: id,
          setup: setupFor(c, human: human),
          squad: picksFor(c, human: human),
          bench: benchFor(c, human: human),
          pitchBoost: f.homeId == id && id == meId ? pitch : 0,
        );
      }
    }
    return RoundInput(
      round: roundNo,
      fixtures: fixtures,
      clubs: inClubs,
      refereeStrictness: refereeColours.indexOf(referee),
    );
  }

  /// Plays the user's fixture for the current round and records every other
  /// fixture of the round so the table is always complete.
  MatchResult? _simulateRound() {
    final c = club;
    if (c == null || schedule.isEmpty) return null;
    final mine = myFixture;
    if (mine == null) {
      // my club is the one resting this round: the rest of the round still
      // plays, the day still passes, but there is no match for me
      final pending = roundFixtures
          .where((f) => !results.containsKey(f.id))
          .toList();
      for (final r in simulateRound(
        roundInputFor(pending, roundNo: currentRound),
      )) {
        final f = pending.firstWhere(
          (x) => x.homeId == r.homeId && x.awayId == r.awayId,
          orElse: () => pending.first,
        );
        results[f.id] = r;
      }
      lastPlayedDay = todayKey;
      lastMatchIncome = 0;
      return null;
    }

    final pending = roundFixtures
        .where((f) => !results.containsKey(f.id))
        .toList();
    for (final r in simulateRound(
      roundInputFor(pending, roundNo: currentRound),
    )) {
      final f = pending.firstWhere(
        (x) => x.homeId == r.homeId && x.awayId == r.awayId,
        orElse: () => pending.first,
      );
      results[f.id] = r;
    }
    final myRes = results[mine.id];
    if (myRes != null) {
      final meClub = club;
      if (meClub != null) {
        final mineGoals =
            myRes.homeId == meClub.id ? myRes.homeGoals : myRes.awayGoals;
        final theirsGoals =
            myRes.homeId == meClub.id ? myRes.awayGoals : myRes.homeGoals;
        final foe = clubById(
            myRes.homeId == meClub.id ? myRes.awayId : myRes.homeId);
        logClubEvent(
          'match',
          'الجولة $currentRound: $mineGoals-$theirsGoals مع ${foe?.ar ?? ''}',
          'Round $currentRound: $mineGoals-$theirsGoals vs ${foe?.en ?? ''}',
        );
      }
      for (final ev in myRes.events) {
        final pid = ev.playerId;
        if (pid == null) continue;
        if (ev.type == 'goal') {
          playerGoals[pid] = (playerGoals[pid] ?? 0) + 1;
        } else if (ev.type == 'card') {
          playerYellows[pid] = (playerYellows[pid] ?? 0) + 1;
        } else if (ev.type == 'red') {
          playerReds[pid] = (playerReds[pid] ?? 0) + 1;
        } else if (ev.type == 'injury' && ev.clubId == c.id) {
          final hurt = playerById(pid);
          if (hurt != null) {
            logClubEvent(
              'injury',
              'إصابة: ${hurt.ar} — الدقيقة ${ev.minute}',
              'Injury: ${hurt.en} — minute ${ev.minute}',
            );
          }
        }
      }
      // Appearances and assists are read off the match itself, never off a
      // summary: the eleven that started, plus every man who came on.
      countMatchInto(myRes, starters: lineup.values.toSet());
      _applyDiscipline(myRes);
      final won =
          (myRes.homeId == c.id ? myRes.homeGoals : myRes.awayGoals) >
          (myRes.homeId == c.id ? myRes.awayGoals : myRes.homeGoals);
      final drew = myRes.homeGoals == myRes.awayGoals;
      _tickPlayers(won: won, drew: drew, lost: !won && !drew);
    }
    lastPlayedDay = todayKey;
    // The server works out a round's money and writes it to the club. Until it
    // has, this phone keeps its own books so the screen is never empty; once
    // the written figure arrives, [refreshEconomy] takes over.
    if (!serverEconomyOwnsRound(currentRound)) {
      if (mine.homeId == c.id) {
        lastMatchIncome = homeMatchIncome();
        budget += lastMatchIncome;
        seasonIncome += lastMatchIncome;
      } else {
        lastMatchIncome = 0;
      }
      final wages = roundWages;
      budget -= wages;
      seasonWages += wages;
      // الرعاية بتتقبض على ماتشات الأرض بس (قرار ٢٢ ديسمبر).
      final sponsor = mine.homeId == club?.id ? sponsorIncome : 0;
      budget += sponsor;
      seasonSponsor += sponsor;
      applySavingsInterest();
    }
    _settleDebt();
    return results[mine.id];
  }

  // ---------- the scout: the third way to buy a player ----------
  static const int scoutPrice = Economy.scoutPrice;
  static const Duration scoutTime = Duration(hours: 1);
  DateTime? scoutEndsAt;
  final List<String> scoutIds = [];

  /// The round the scout went out in. One run a round, like OSM.
  int scoutRound = 0;

  /// The doctor and the lawyer are limited per season, so they are a decision
  /// and not a button pressed after every knock.
  static const int doctorLimit = 2;
  static const int lawyerLimit = 2;
  int doctorUsed = 0;
  int lawyerUsed = 0;

  /// A suspension that came from a third yellow cannot be appealed, and a
  /// player gets one appeal a season (OSM S8).
  final Set<String> thirdYellowBan = {};
  final Set<String> appealed = {};

  int get doctorLeft => doctorLimit - doctorUsed;
  int get lawyerLeft => lawyerLimit - lawyerUsed;

  /// The doctor cuts one day off a knock. He cannot make a man fit for a match
  /// he is already out of, and he never works on a healthy player.
  String? useDoctor(String playerId) {
    final days = injuryDays[playerId] ?? 0;
    if (days <= 0) return 'FIT';
    if (doctorLeft <= 0) return 'LIMIT';
    if (budget < Economy.doctorPrice) return 'MONEY';
    budget -= Economy.doctorPrice;
    doctorUsed++;
    injuryDays[playerId] = days > 1 ? days - 1 : 1;
    notifyListeners();
    _persist();
    return null;
  }

  /// The lawyer cuts one match off a ban, the same way.
  String? useLawyer(String playerId) {
    final days = banDays[playerId] ?? 0;
    if (days <= 0) return 'CLEAN';
    if (thirdYellowBan.contains(playerId)) return 'NOAPPEAL';
    if (appealed.contains(playerId)) return 'APPEALED';
    if (lawyerLeft <= 0) return 'LIMIT';
    if (budget < Economy.lawyerPrice) return 'MONEY';
    budget -= Economy.lawyerPrice;
    lawyerUsed++;
    appealed.add(playerId);
    banDays[playerId] = days > 1 ? days - 1 : 1;
    notifyListeners();
    _persist();
    return null;
  }

  /// Legends already dropped into this season's market, so nobody appears twice.
  final List<String> legendSeen = [];

  /// How often a group of legends drops: every few rounds, at random.
  static const int legendDropEvery = 4;

  /// The league ledger: one agreed result per match. Swapped for the in-memory
  /// version in tests and when there is no account.
  /// Starts in memory; main() swaps in the Firestore ledger once Firebase is
  /// up, so nothing constructs a Firestore client before the app exists.
  MatchLedger ledger = MemoryLedger();
  static const String seasonId = '2026-2027';

  /// A due round has not been received from the game server.
  bool roundAwaitingFirstOpen = false;

  /// Season ratings, summed per player, so the average can be shown and kept.
  final Map<String, double> ratingSum = {};
  final Map<String, int> ratingGames = {};

  bool get scoutRunning =>
      scoutEndsAt != null && appNow().isBefore(scoutEndsAt!);
  bool get scoutReady =>
      scoutEndsAt != null && !appNow().isBefore(scoutEndsAt!);

  /// Sends the scout with up to six criteria. A blank criterion is simply not
  /// applied, which is how OSM's scout works: set what you care about and
  /// leave the rest open.
  String? sendScout({
    required String group,
    required int minRating,
    int? maxAge,
    int? maxValue,
    String nat = 'ALL', // ALL | EG | FOREIGN
    int? clubId,
  }) {
    if (scoutRunning) return 'BUSY';
    if (scoutRound == currentRound) return 'ROUND';
    if (budget < scoutPrice) return 'MONEY';
    budget -= scoutPrice;
    final r = Random(appNow().millisecondsSinceEpoch);
    bool fits(Player p) {
      if (group != 'ALL' && p.grp != group) return false;
      if ((p.rating ?? 0) < minRating) return false;
      if (maxAge != null && (p.age ?? 99) > maxAge) return false;
      if (maxValue != null && marketValue(p) > maxValue) return false;
      final isEg =
          (p.nat ?? '') == 'EG' || (p.nat ?? '').toLowerCase() == 'egypt';
      if (nat == 'EG' && !isEg) return false;
      if (nat == 'FOREIGN' && isEg) return false;
      if (clubId != null && !_clubHasPlayer(clubId, p.id)) return false;
      return true;
    }

    final pool = <Player>[];
    for (final c in clubs) {
      if (c.id == club?.id) continue;
      for (final p in c.players) {
        if (!fits(p)) continue;
        pool.add(p);
      }
    }
    // OSM: when nothing matches exactly, the scout brings players close to the
    // brief rather than an empty list. Paid money never comes back empty-handed.
    if (pool.isEmpty) {
      for (final c in clubs) {
        if (c.id == club?.id) continue;
        for (final p in c.players) {
          if (group != 'ALL' && p.grp != group) continue;
          pool.add(p);
        }
      }
    }
    if (pool.isEmpty) {
      for (final c in clubs) {
        if (c.id == club?.id) continue;
        pool.addAll(c.players);
      }
    }
    if (pool.isEmpty) {
      budget += scoutPrice;
      return 'EMPTY';
    }
    pool.shuffle(r);
    scoutIds
      ..clear()
      ..addAll(pool.take(3).map((p) => p.id));
    // OSM: a player the scout finds goes on the transfer list, not into a
    // private envelope. Rivals can sign him, so he has to be visible.
    for (final id in scoutIds) {
      if (market.any((l) => l.playerId == id)) continue;
      final p = playerById(id);
      if (p == null) continue;
      market.add(Listing(id, _ownerClubOf(id) ?? 0, scoutFeeFor(p), 3));
    }
    scoutEndsAt = appNow().add(scoutTime);
    scoutRound = currentRound;
    notifyListeners();
    _persist();
    return null;
  }

  /// What the scout costs to sign a player he found: his value plus a fee.
  int scoutFeeFor(Player p) => (marketValue(p) * 1.15).round();

  int? _ownerClubOf(String playerId) {
    for (final c in clubs) {
      for (final p in c.players) {
        if (p.id == playerId) return c.id;
      }
    }
    return null;
  }

  bool _clubHasPlayer(int clubId, String playerId) =>
      _ownerClubOf(playerId) == clubId;

  String? signScouted(String playerId) {
    final p = playerById(playerId);
    if (p == null) return 'UNKNOWN';
    final from = clubOfPlayer(playerId);
    if (from == null || from.id == club?.id) return 'UNKNOWN';
    if ((club?.players.length ?? 0) >= maxSquad) return 'FULL';
    final fee = scoutFeeFor(p);
    if (budget < fee) return 'MONEY';
    budget -= fee;
    from.players.removeWhere((x) => x.id == playerId);
    club!.players.add(p);
    bought.add(playerId);
    scoutIds.remove(playerId);
    notifyListeners();
    _persist();
    return null;
  }

  /// Signs a player the scout found. A club the game runs can be paid and the
  /// player moves; a club a real manager holds has to agree, so the phone only
  /// asks the server and the manager's own listing settles it.
  Future<String> signScoutedSafely(String playerId) async {
    final from = clubOfPlayer(playerId);
    if (!firebaseReady || from == null) return signScouted(playerId) ?? 'DONE';
    final me = club;
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      uid = null;
    }
    if (me == null || uid == null) return 'UNKNOWN';
    final p = playerById(playerId);
    if (p == null) return 'UNKNOWN';
    if (me.players.length >= maxSquad) return 'FULL';
    final sent = await gameRepo.requestPurchase(
      seasonId: seasonId,
      uid: uid,
      clubId: me.id,
      playerId: playerId,
      price: scoutFeeFor(p),
    );
    return sent ? 'ASKED' : 'FAILED';
  }

  /// Legends standing in the market right now: the ones with a live listing.
  List<Player> get legendsOnMarket {
    final out = <Player>[];
    for (final l in market) {
      if (!l.playerId.startsWith('legend')) continue;
      final p = LegendPool.byId(l.playerId);
      if (p != null) out.add(p);
    }
    return out;
  }

  int? legendPrice(String id) {
    for (final l in market) {
      if (l.playerId == id) return l.price;
    }
    return null;
  }

  /// Signs a legend from the market at his listing price.
  String? buyLegend(String id) {
    final p = LegendPool.byId(id);
    if (p == null) return 'UNKNOWN';
    final price = legendPrice(id);
    if (price == null) return 'GONE';
    if ((club?.players.length ?? 0) >= maxSquad) return 'FULL';
    if (budget < price) return 'MONEY';
    budget -= price;
    club!.players.add(p);
    bought.add(id);
    market.removeWhere((l) => l.playerId == id);
    Notifications.I.push(GameNotices.sold(p.ar, p.en));
    notifyListeners();
    _persist();
    return null;
  }

  // ---------- staff: the doctor and the lawyer ----------
  //
  // One set of rules for both entry points (the player's sheet and the staff
  // screen): a doctor visit costs 10% of the club account and cuts exactly one
  // day off a knock, twice a season; an appeal costs 15% and cuts one match
  // off a ban, twice a season (game rules §16).
  DateTime? lastTreatmentAt;
  DateTime? lastAppealAt;
  static int get doctorPrice => Economy.doctorPrice;
  static int get lawyerPrice => Economy.lawyerPrice;

  bool get doctorReady => doctorLeft > 0;
  bool get lawyerReady => lawyerLeft > 0;

  /// The same visit as [useDoctor], for the player's own sheet. The code the
  /// screen understands is kept, but the rules are the season's, not a clock.
  String? treatInjury(Player p) {
    final code = useDoctor(p.id);
    return code == 'LIMIT' ? 'WAIT' : code;
  }

  /// The same appeal as [useLawyer].
  String? appealBan(Player p) {
    final code = useLawyer(p.id);
    return code == 'LIMIT' ? 'WAIT' : code;
  }

  /// Test hook for the debt rule.
  void settleDebtForTest() => _settleDebt();

  /// OSM rule: a club in the red loses players for a token fee until it is
  /// back in the black. Same here, one player per pass, cheapest first.
  void _settleDebt() {
    final c = club;
    if (c == null || budget >= 0) return;
    final pool = [...c.players]
      ..sort((a, b) => marketValue(a).compareTo(marketValue(b)));
    for (final p in pool) {
      if (budget >= 0) break;
      if (c.players.length <= 13) break;
      final fee = (marketValue(p) * 0.25).round();
      budget += fee;
      c.players.removeWhere((x) => x.id == p.id);
      sold.add(p.id);
      lineup.removeWhere((k, v) => v == p.id);
      lastSaleNote = '${p.ar}|${p.en}|$fee';
      Notifications.I.push(GameNotices.sold(p.ar, p.en));
    }
    notifyListeners();
  }

  void advanceRound() {
    // One round a day at most: a second call on the same calendar day does
    // nothing, so no path can make four rounds land in two days.
    if (playedToday) return;
    final maxRound = schedule.isEmpty
        ? 1
        : schedule.map((f) => f.round).reduce(max);
    if (currentRound < maxRound) {
      currentRound++;
      notifyListeners();
      _persist();
    }
  }

  List<LeagueRow> get table {
    if (schedule.isEmpty) return const [];
    _maybeSplit();
    if (!splitDone) {
      return _byName(
        buildTable(
          clubs.map((c) => c.id).toList(),
          results.values.toList(),
        ),
      );
    }
    // Each group is sorted inside itself: a championship club never falls
    // below a relegation club, whatever the points say after the split.
    return [
      ..._byName(groupTable(champGroup)),
      ..._byName(groupTable(relGroup)),
    ];
  }

  /// The engine breaks a full tie (same points, goal difference and goals
  /// scored) by club id, which means nothing to a manager. On screen the last
  /// word goes to the club's name, so a new season starts in a readable order
  /// instead of an id order.
  List<LeagueRow> _byName(List<LeagueRow> rows) {
    final named = [
      for (final r in rows)
        (row: r, name: clubById(r.clubId)?.name(true) ?? ''),
    ];
    named.sort((a, b) {
      final p = b.row.points.compareTo(a.row.points);
      if (p != 0) return p;
      final d = b.row.gd.compareTo(a.row.gd);
      if (d != 0) return d;
      final g = b.row.gf.compareTo(a.row.gf);
      if (g != 0) return g;
      return a.name.compareTo(b.name);
    });
    return named.map((e) => e.row).toList();
  }

  /// The board's target for a club, read from where the club stands in the
  /// league's own strength order at the start of the season. Nothing invented:
  /// the bands are the league's own split (top 7 make the championship group)
  /// and the relegation places at the bottom.
  ({String ar, String en, int target}) seasonGoalFor(int clubId) {
    final order = [...?league?.clubs]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    final idx = order.indexWhere((c) => c.id == clubId);
    final place = idx < 0 ? order.length : idx + 1;
    if (place <= 3) {
      return (ar: 'الفوز بالدوري', en: 'Win the league', target: 1);
    }
    if (place <= championshipSize) {
      return (
        ar: 'التأهل للمجموعة الأولى',
        en: 'Reach the championship group',
        target: championshipSize,
      );
    }
    if (place <= order.length - 3) {
      return (ar: 'مركز في النص', en: 'Finish mid-table', target: 14);
    }
    return (ar: 'البقاء في الدوري', en: 'Stay up', target: 18);
  }

  int rankOf(int clubId) {
    final t = table;
    for (var i = 0; i < t.length; i++) {
      if (t[i].clubId == clubId) return i + 1;
    }
    return 0;
  }

  // ---- Missions and achievements -------------------------------------------
  // Everything is read back from state the game already keeps, so a mission's
  // progress always matches the scores, transfers and cup run on the screens.

  MissionStats get missionStats {
    final me = club?.id;
    var played = 0, wins = 0, draws = 0, losses = 0, gf = 0, ga = 0, clean = 0;
    var streak = 0, best = 0;
    if (me != null && schedule.isNotEmpty) {
      final mine =
          schedule.where((f) => f.homeId == me || f.awayId == me).toList()
            ..sort((a, b) => a.round.compareTo(b.round));
      for (final f in mine) {
        final r = results[f.id];
        if (r == null) continue;
        played++;
        final home = f.homeId == me;
        final my = home ? r.homeGoals : r.awayGoals;
        final op = home ? r.awayGoals : r.homeGoals;
        gf += my;
        ga += op;
        if (op == 0) clean++;
        if (my >= op) {
          streak++;
          if (streak > best) best = streak;
          if (my > op) {
            wins++;
          } else {
            draws++;
          }
        } else {
          losses++;
          streak = 0;
        }
      }
    }
    var points = 0;
    if (me != null) {
      for (final row in table) {
        if (row.clubId == me) {
          points = row.points;
          break;
        }
      }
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
      bought: bought.length,
      sold: sold.length,
      devSpent: boosts.values.fold(0, (a, b) => a + b),
      cupRound: cupRound,
      cupWon: (me != null && cupChampionId == me) ? 1 : 0,
      superWon: (me != null && superWinnerId == me) ? 1 : 0,
      rank: me == null ? 0 : rankOf(me),
      points: points,
      topStreak: topStreak,
    );
  }

  List<MissionView> get missions =>
      buildMissionViews(missionStats, claimedMissions);

  int get claimableRewards => claimableCount(missions);

  MissionView? missionById(String id) {
    for (final m in missions) {
      if (m.def.id == id) return m;
    }
    return null;
  }

  /// Pays a finished mission once. Returns null on success, or the reason.
  String? claimMission(String id) {
    final m = missionById(id);
    if (m == null) return 'UNKNOWN';
    if (m.claimed) return 'CLAIMED';
    if (!m.done) return 'NOT_READY';
    claimedMissions.add(id);
    budget += m.def.reward;
    _persist();
    notifyListeners();
    return null;
  }

  /// Hands the current round to the server before kick-off, once for the
  /// whole league, so every phone shows the same result. Safe to call often:
  /// the server keeps the round it already has.
  Future<void> stageNextRound() async {
    final c = club;
    if (c == null || schedule.isEmpty) return;
    if (!firebaseReady) return;
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      uid = null;
    }
    if (uid == null) return;
    final round = currentRound;
    final fixtures = schedule.where((f) => f.round == round).toList();
    if (fixtures.isEmpty) return;
    // An eleven short of eleven cannot be staged: the server would reject the
    // whole round and nobody in the league would see a result.
    if (!lineupComplete) {
      Notifications.I.push(GameNotices.missingPlayers(11 - startingXI.length));
      return;
    }
    final kickoff = kickoffFor(round);
    if (!appNow().isBefore(kickoff)) return;
    final managers = await gameRepo.readManagers(seasonId);
    final input = roundInputFor(fixtures, roundNo: round);
    await gameRepo.stageRound(
      seasonId: seasonId,
      round: round,
      kickoffAt: kickoff,
      fixtureIds: [
        for (final f in fixtures) '${f.round}_${f.homeId}_${f.awayId}',
      ],
      inputJson: jsonEncode(roundInputJson(input)),
      managerUidByClub: managers,
    );
  }

  Future<String?> _submitSelectedLineup(String uid) async {
    final c = club;
    if (c == null || !lineupComplete || settingsLocked || myFixture == null)
      return null;
    final round = currentRound;
    final entry = ClubRoundInput(
      clubId: c.id,
      setup: setupFor(c, human: true),
      squad: picksFor(c, human: true),
      bench: benchFor(c, human: true),
      pitchBoost: pitchHomeBoost,
    );
    return gameRepo.submitRoundLineup(
      seasonId: seasonId,
      round: round,
      clubId: c.id,
      uid: uid,
      payload: jsonEncode(clubRoundJson(entry)),
    );
  }

  Future<void> _persist() async {
    if (!firebaseReady) return;
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return;
    }
    if (uid == null) return;
    final mine = club;
    if (mine != null) {
      // Keep the server's copy of this club current: it is what a purchase
      // settles against.
      unawaited(
        gameRepo.writeClub(
          seasonId: seasonId,
          uid: uid,
          clubId: mine.id,
          budget: budget,
          playerIds: mine.players.map((p) => p.id).toList(),
          // What the server needs to work out this round's money itself.
          facts: {
            'stadium_capacity': stadiumCapacity,
            'capacity_build_days': capacityBuildDays,
            'ticket_price': ticketPrice,
            'savings': savings,
            'squad_value': mine.players.fold<int>(
              0,
              (a, p) => a + marketValue(p),
            ),
          },
        ),
      );
    }
    saving = true;
    final state = GameState(
      clubId: club?.id,
      schemaVersion: 2,
      round: currentRound,
      results: results.map(
        (k, v) => MapEntry(k, '${v.homeGoals}-${v.awayGoals}'),
      ),
      lineup: Map<String, String>.from(lineup),
      tactic: tactic,
      press: press,
      formation: formationCode,
      style: plan,
      plan: plan,
      pressSlider: pressSlider,
      styleSlider: styleSlider,
      tempoSlider: tempoSlider,
      lineAttack: lineAttack,
      lineMid: lineMid,
      lineDef: lineDef,
      marking: marking,
      offsideTrap: offsideTrap,
      tackling: tackling,
      trainingFocus: trainingFocus,
      sessions: [
        for (final x in sessions)
          if (x != null) x.encode(),
      ],
      trainPoints: Map<String, int>.from(trainPoints),
      devPoints: devPoints,
      boosts: Map<String, int>.from(boosts),
      budget: budget,
      capacityLevel: capacityLevel,
      pitchLevel: pitchLevel,
      trainingLevel: trainingLevel,
      capacityBuildDays: capacityBuildDays,
      pitchBuildDays: pitchBuildDays,
      trainingBuildDays: trainingBuildDays,
      seasonIncome: seasonIncome,
      seasonWages: seasonWages,
      seasonSponsor: seasonSponsor,
      market: market.map((l) => l.encode()).toList(),
      asks: Map<String, int>.from(myAsks),
      offers: offers.map((o) => o.encode()).toList(),
      lastPosition: lastPosition,
      managerName: managerName,
      clubNicknameAr: clubNicknameAr,
      clubNicknameEn: clubNicknameEn,
      recentDeals: recentDeals.map((d) => d.encode()).toList(),
      resigned: resigned,
      specialists: Map<String, String>.from(specialists),
      cup: cupTies
          .map((t) => '${t.round}|${t.homeId}|${t.awayId}|${t.encode()}')
          .toList(),
      cupRound: cupRound,
      cupSettled: cupSettled.toList(),
      cupChampion: cupChampionId,
      superHome: superHomeId,
      superAway: superAwayId,
      superHomeGoals: superHomeGoals,
      superAwayGoals: superAwayGoals,
      superWinner: superWinnerId,
      bought: bought.toList(),
      sold: sold.toList(),
      seasonStart: seasonStart?.toIso8601String(),
      lastPlayedDay: lastPlayedDay,
      friendliesDay: friendliesDay,
      friendliesToday: friendliesToday,
      friendlyLog: List<String>.from(friendlyLog),
      lastTickDayNo: lastTickDayNo,
      lastOfficialRound: lastOfficialRound,
      matchWatched: matchWatched,
      scoutEnds: scoutEndsAt?.millisecondsSinceEpoch,
      scoutIds: List<String>.from(scoutIds),
      ratingSum: Map<String, double>.from(ratingSum),
      ratingGames: Map<String, int>.from(ratingGames),
      legendSeen: List<String>.from(legendSeen),
      legendDropRound: legendDropRound,
      claimedMissions: claimedMissions.toList(),
      seasonClubIds: (_seasonClubs ?? const <Club>[]).map((c) => c.id).toList(),
      seasonNumber: seasonNumber,
    );
    final err =
        await gameRepo.save(uid, state) ?? await _submitSelectedLineup(uid);
    if (err == null) unawaited(stageNextRound());
    if (err != null) {
      saveError = err;
      notifyListeners();
    } else if (saveError != null) {
      saveError = null;
      notifyListeners();
    }
    saving = false;
  }

  Future<void> restore(GameState g) async {
    currentRound = g.round;
    lastOfficialRound = g.lastOfficialRound;
    lastPlayedDay = g.lastPlayedDay;
    friendliesDay = g.friendliesDay;
    friendliesToday = g.friendliesToday;
    friendlyLog
      ..clear()
      ..addAll(g.friendlyLog);
    if (lastTickDayNo == 0) {
      lastTickDayNo = g.lastTickDayNo > 0 ? g.lastTickDayNo : seasonDay;
    }
    matchWatched = g.matchWatched;
    scoutEndsAt = g.scoutEnds == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(g.scoutEnds!);
    scoutIds
      ..clear()
      ..addAll(g.scoutIds);
    scoutRound = g.scoutRound ?? 0;
    stadiumName = g.stadiumName;
    ratingSum
      ..clear()
      ..addAll(g.ratingSum);
    ratingGames
      ..clear()
      ..addAll(g.ratingGames);
    legendSeen
      ..clear()
      ..addAll(g.legendSeen);
    legendDropRound = g.legendDropRound;
    tactic = g.tactic;
    press = g.press;
    formationCode = g.formation;
    plan = g.style;
    plan = g.plan;
    pressSlider = g.pressSlider;
    styleSlider = g.styleSlider;
    tempoSlider = g.tempoSlider;
    lineAttack = g.lineAttack;
    lineMid = g.lineMid;
    lineDef = g.lineDef;
    marking = g.marking;
    offsideTrap = g.offsideTrap;
    tackling = g.tackling;
    trainingFocus = g.trainingFocus;
    for (var i = 0; i < sessions.length; i++) {
      sessions[i] = null;
    }
    for (final raw in g.sessions) {
      final x = TrainingSession.decode(raw);
      if (x != null && x.slot >= 0 && x.slot < sessions.length) {
        sessions[x.slot] = x;
      }
    }
    trainPoints
      ..clear()
      ..addAll(g.trainPoints);
    devPoints = g.devPoints;
    boosts
      ..clear()
      ..addAll(g.boosts);
    budget = g.budget;
    claimedMissions
      ..clear()
      ..addAll(g.claimedMissions);
    seasonNumber = g.seasonNumber;
    if (g.seasonClubIds.isNotEmpty) {
      final list = <Club>[];
      for (final id in g.seasonClubIds) {
        final c = anyClubById(id);
        if (c != null) list.add(c);
      }
      if (list.length == g.seasonClubIds.length) _seasonClubs = list;
    }
    capacityLevel = g.capacityLevel;
    pitchLevel = g.pitchLevel;
    trainingLevel = g.trainingLevel;
    capacityBuildDays = g.capacityBuildDays;
    pitchBuildDays = g.pitchBuildDays;
    trainingBuildDays = g.trainingBuildDays;
    seasonIncome = g.seasonIncome;
    seasonWages = g.seasonWages;
    seasonSponsor = g.seasonSponsor;
    market
      ..clear()
      ..addAll(g.market.map(Listing.decode).whereType<Listing>());
    myAsks
      ..clear()
      ..addAll(g.asks);
    offers
      ..clear()
      ..addAll(g.offers.map(Offer.decode).whereType<Offer>());
    lastPosition = g.lastPosition;
    managerName = g.managerName;
    clubNicknameAr = g.clubNicknameAr;
    clubNicknameEn = g.clubNicknameEn;
    recentDeals
      ..clear()
      ..addAll(g.recentDeals.map(TransferDeal.decode).whereType<TransferDeal>());
    resigned = g.resigned;
    specialists
      ..clear()
      ..addAll(g.specialists);
    cupRound = g.cupRound;
    cupSettled
      ..clear()
      ..addAll(g.cupSettled);
    cupChampionId = g.cupChampion;
    superHomeId = g.superHome;
    superAwayId = g.superAway;
    superHomeGoals = g.superHomeGoals;
    superAwayGoals = g.superAwayGoals;
    superWinnerId = g.superWinner;
    cupTies.clear();
    for (final row in g.cup) {
      final parts = row.split('|');
      if (parts.length < 4) continue;
      final t = CupTie(
        int.tryParse(parts[0]) ?? 0,
        int.tryParse(parts[1]) ?? 0,
        int.tryParse(parts[2]) ?? 0,
      );
      final sc = parts[3].split('-');
      if (sc.length >= 4) {
        t.homeGoals = int.tryParse(sc[0]);
        t.awayGoals = int.tryParse(sc[1]);
        t.penHome = int.tryParse(sc[2]);
        t.penAway = int.tryParse(sc[3]);
        if (sc.length >= 6) {
          t.etHome = int.tryParse(sc[4]);
          t.etAway = int.tryParse(sc[5]);
        }
      }
      cupTies.add(t);
    }
    bought
      ..clear()
      ..addAll(g.bought);
    sold
      ..clear()
      ..addAll(g.sold);
    _applyTransfers();
    seasonStart = g.seasonStart == null
        ? null
        : DateTime.tryParse(g.seasonStart!);
    // The shared season document is the calendar every manager plays, so it
    // wins over the saved copy whenever it can be read — and the round is
    // worked out from it again. A save that carries a round the calendar has
    // not reached (an old season, a hand-edited document) is corrected here
    // instead of being trusted: قرار محمد (٢٦ ديسمبر ٢٠٢٦) الموسم يبدأ
    // بتلات أيام إعداد والعدّ بيتصفّر.
    if (firebaseReady) {
      final shared = await SeasonCloud.I.ensureSeasonStart();
      if (shared != null) {
        seasonStart = shared;
        final byCalendar = SeasonCloud.I.roundFor(
          shared,
          prepDays: currentPrepDays,
          maxRound: leagueRounds,
        );
        if (byCalendar != currentRound) currentRound = byCalendar;
      }
    }
    // The preparation days are part of the calendar again, so a save's start
    // date means what it always meant. Nothing to shift.
    if (cupTies.any((tie) => tie.homeId >= 9001 || tie.awayId >= 9001)) {
      // Existing legacy cup ties keep their stored clubs until a new season.
      _buildCupExtras();
    }
    if (cupTies.isEmpty) _buildCup();
    lineup.clear();
    lineup.addAll(g.lineup);
    pruneLineup();
    dedupeLineup();
    results.clear();
    for (final e in g.results.entries) {
      final parts = e.value.split('-');
      if (parts.length != 2) continue;
      final f = schedule.where((x) => x.id == e.key).toList();
      if (f.isEmpty) continue;
      final hg = int.tryParse(parts[0]) ?? 0;
      final ag = int.tryParse(parts[1]) ?? 0;
      results[e.key] = MatchResult(
        homeId: f.first.homeId,
        awayId: f.first.awayId,
        homeGoals: hg,
        awayGoals: ag,
        homePossession: 50,
        homeShots: 0,
        awayShots: 0,
        homeOnTarget: 0,
        awayOnTarget: 0,
        events: const [],
        motmAr: '',
        motmEn: '',
      );
    }
    notifyListeners();
  }

  void attachAuth() {
    if (!firebaseReady) return;
    _authSub?.cancel();
    _authSub = FirebaseAuth.instance.authStateChanges().listen((u) {
      user = u == null
          ? null
          : UserSession(
              email: u.email ?? '',
              name: (u.displayName?.isNotEmpty ?? false)
                  ? u.displayName!
                  : (u.email ?? '').split('@').first,
            );
      if (u == null) {
        league = null;
        club = null;
        lineup.clear();
      }
      notifyListeners();
      if (u != null && league == null) loadLeague();
      if (u != null) watchNewManagers();
    });
  }

  String demoScreen = 'home';

  Future<void> loadDemo() async {
    try {
      league = await fallback.load();
      await loadDivisionBelow();
      _buildSchedule();
      if (clubs.isNotEmpty) {
        club = clubs.first;
        // ---- development tools, not part of the game ----
        // Everything under this line is reached only by a query parameter on a
        // debug build, used to set up a screenshot. A player who simply opens
        // the app never runs any of it, and none of it makes up a number: the
        // rounds it plays are played by the real engine.
        // ?club=<id> — open the game on any club (dev tool only)
        // Screenshot builds can point at any club: ?club=<id>
        final demoClub = int.tryParse(Uri.base.queryParameters['club'] ?? '');
        if (demoClub != null) {
          for (final c in clubs) {
            if (c.id == demoClub) {
              club = c;
              break;
            }
          }
        }
        lineup.clear();
        if (Uri.base.queryParameters['empty'] != '1') {
          lineup.addAll(defaultLineup(club!));
        }
        // Screenshot build: force reckless tackling so reds and the tactical
        // change show up in the demo match.
        if (Uri.base.queryParameters['red'] == '1') tackling = 'reckless';
        _initAiClubs();
        currentRound = 1;
        lastOfficialRound = 0;
        scoutEndsAt = null;
        scoutIds.clear();
        scoutRound = 0;
        doctorUsed = 0;
        lawyerUsed = 0;
        thirdYellowBan.clear();
        appealed.clear();
        savings = 0;
        savingsEarned = 0;
        results.clear();
        // The game always opens on round one, day one. A screenshot that needs
        // a season in progress asks for it with ?played=<rounds>.
        seasonStart = appNow();
        // The cup draw is seeded by the season start, so draw it after it.
        _buildCup();
        lastTickDayNo = 0;
        // ?played=<rounds> — play real rounds with the real engine (dev tool)
        final played =
            int.tryParse(Uri.base.queryParameters['played'] ?? '') ?? 0;
        for (var i = 0; i < played; i++) {
          // a played round is a day: training, building and the market tick too
          lastTickDayNo = 0;
          seasonStart = appNow().subtract(Duration(days: i + 1));
          _tickDays();
          _maybeSplit();
          _simulateRound();
          currentRound++;
        }
        if (played > 0) _syncCup();
        // ?today=1 — play the current round too, by the real engine, so the
        // match report can be opened (dev tool only).
        // ?ledger=<state> — the league-ledger states without a second device
        // (dev tool only).
        if (Uri.base.queryParameters['legends'] == '1') {
          currentRound = 5;
          seasonStart = appNow();
          dropLegendsIfDue();
        }
        if (Uri.base.queryParameters['waiting'] == '1') {
          roundAwaitingFirstOpen = true;
        }
        if (Uri.base.queryParameters['today'] == '1') {
          _simulateRound();
          currentRound++;
          _syncCup();
        }
      }
      // The demo plays nine rounds, and an injury can empty a slot on the way,
      // so the screenshot build tops the eleven back up.
      if (Uri.base.queryParameters['empty'] != '1') {
        fillLineupByPosition();
      }
      if (Uri.base.queryParameters['watched'] == '1') {
        matchWatched = true;
      }
      if (Uri.base.queryParameters['locked'] == '1') {
        lastPlayedDay = todayKey;
        matchWatched = false;
      }
      if (Uri.base.queryParameters['autofill'] == '1') {
        fillLineupByPosition();
      }
      if (Uri.base.queryParameters['badlineup'] == '1' && club != null) {
        // Screenshot build: a striker in goal and a defender up front.
        final gkSlot = slots.firstWhere((x) => x.group == 'GK');
        final stSlot = slots.lastWhere((x) => x.group == 'FWD');
        final striker = club!.players.firstWhere((p) => p.grp == 'FWD');
        final defender = club!.players.firstWhere((p) => p.grp == 'DEF');
        lineup[gkSlot.key] = striker.id;
        lineup[stSlot.key] = defender.id;
      }
      user = const UserSession(email: '', name: 'محمد');
      // Screenshot build for the season-rollover screen: play a season out.
      if (Uri.base.queryParameters['screen'] == 'rollover') demoRollSeason();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> loadLeague() async {
    if (loadingLeague) return;
    loadingLeague = true;
    loadError = null;
    notifyListeners();
    try {
      final serverLeague = await repo.load();
      // The league is the roster the phones ship with. The server only says
      // who holds which club, so a server with no clubs, or with one claim
      // written and nothing else, still shows all twenty clubs — and a club
      // id the roster does not carry never reaches the table or the season.
      final roster = await fallback.load();
      league = mergeLeague(serverLeague, roster);
      await loadDivisionBelow();
      _buildSchedule();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final g = await gameRepo.load(uid);
        if (g != null) {
          if (g.clubId != null) {
            final c = clubById(g.clubId!);
            if (c != null && club == null) {
              club = c;
            }
          }
          await restore(g);
        }
        // A manager who is already signed in and holds a club is not asked to
        // pick one again: the claim he made is the record, even if this
        // install never wrote its own profile yet.
        if (club == null) {
          final held = await SeasonCloud.I.heldClubId(uid);
          if (held != null) {
            final c = clubById(held);
            if (c != null) {
              club = c;
              _publishProfile(c);
            }
          }
        }
      }
    } catch (e) {
      loadError = e.toString();
      try {
        league ??= await fallback.load();
        _buildSchedule();
      } catch (_) {}
    }
    loadingLeague = false;
    notifyListeners();
  }

  void toggleLang() {
    arabic = !arabic;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUp(String email, String password) async {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final prefix = email.trim().split('@').first;
    await cred.user?.updateDisplayName(prefix);
  }

  /// The project's OAuth web client. On Android Google sign-in returns the id
  /// token through it (serverClientId); on the web it is the client id itself.
  static const String googleClientId =
      '303761148586-2ihk5esp15upk0g2s7mouilskbe99o4n.apps.googleusercontent.com';

  /// Signs in with a Google account and links it to the same Firebase user.
  /// Returns false when the manager closed the Google sheet.
  Future<bool> signInWithGoogle() async {
    final google = GoogleSignIn(
      clientId: kIsWeb ? googleClientId : null,
      serverClientId: googleClientId,
    );
    final account = await google.signIn();
    if (account == null) return false;
    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: auth.idToken,
      accessToken: auth.accessToken,
    );
    await FirebaseAuth.instance.signInWithCredential(credential);
    return true;
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
    user = null;
    club = null;
    league = null;
    lineup.clear();
    notifyListeners();
  }

  // ---------- the analyst on a club the game runs itself ----------
  DateTime? aiScoutEndsAt;
  int aiScoutClub = 0;

  bool get aiScoutRunning =>
      aiScoutEndsAt != null && appNow().isBefore(aiScoutEndsAt!);
  bool get aiScoutReady =>
      aiScoutEndsAt != null && !appNow().isBefore(aiScoutEndsAt!);

  /// An hour with the analyst on a club the game runs. Paid from the club
  /// account like any other order.
  String? startAiScout(int clubId) {
    if (aiScoutRunning) return 'BUSY';
    if (!spendGameMoney(Scouting.analystPrice)) return 'MONEY';
    aiScoutClub = clubId;
    aiScoutEndsAt = appNow().add(Scouting.analystTime);
    notifyListeners();
    _persist();
    return null;
  }

  /// The launch reset, run once when the final version goes out: the shared
  /// season and every club booking are wiped on the server, this manager's
  /// saved game is deleted, and the app is left on the club pick with the
  /// season not started. The first manager who signs after it starts day one.
  Future<bool> resetSeasonForLaunch() async {
    final ok = await SeasonCloud.I.resetForLaunch();
    final uid = uidOrEmpty;
    if (uid.isNotEmpty) {
      await gameRepo.clear(uid);
    }
    club = null;
    results.clear();
    currentRound = 1;
    seasonStart = null;
    lastPlayedDay = null;
    lastTickDayNo = 0;
    matchWatched = false;
    lineup.clear();
    market.clear();
    myAsks.clear();
    bought.clear();
    sold.clear();
    cupTies.clear();
    claimedMissions.clear();
    fitness.clear();
    morale.clear();
    injuryDays.clear();
    yellows.clear();
    banDays.clear();
    boosts.clear();
    progress.clear();
    for (var i = 0; i < sessions.length; i++) {
      sessions[i] = null;
    }
    trainPoints.clear();
    _sessionsToday.clear();
    scoutEndsAt = null;
    scoutIds.clear();
    scoutRound = 0;
    doctorUsed = 0;
    lawyerUsed = 0;
    thirdYellowBan.clear();
    appealed.clear();
    budget = Economy.startingBudget;
    capacityLevel = 0;
    pitchLevel = 0;
    trainingLevel = 0;
    capacityBuildDays = 0;
    pitchBuildDays = 0;
    trainingBuildDays = 0;
    lastMatchIncome = 0;
    seasonIncome = 0;
    seasonWages = 0;
    seasonSponsor = 0;
    seasonNumber = 1;
    devPoints = 3;
    notifyListeners();
    return ok;
  }

  void _applyTransfers() {
    final c = club;
    if (c == null) return;
    for (final id in sold) {
      c.players.removeWhere((p) => p.id == id);
    }
    final have = c.players.map((p) => p.id).toSet();
    for (final id in bought) {
      if (have.contains(id)) continue;
      final p = playerById(id);
      if (p != null) c.players.add(p);
    }
    lineup.removeWhere((k, v) => sold.contains(v));
  }

  /// Takes the club for this manager. The club is exclusive, claimed in a
  /// Firestore transaction: [lastClaim] says whether it was taken by somebody
  /// else or the claim itself could not go through.
  ClaimOutcome lastClaim = ClaimOutcome.ok;

  Future<bool> pickClub(Club c) async {
    lastClaim = ClaimOutcome.ok;
    if (firebaseReady) {
      final start = await SeasonCloud.I.ensureSeasonStart();
      final uid = _uid();
      if (uid != null) {
        final claim = await SeasonCloud.I.claimClub(
          uid: uid,
          displayName: user?.name ?? '',
          clubId: c.id,
        );
        lastClaim = claim;
        if (claim != ClaimOutcome.ok) return false;
      }
      // One season for everybody: a manager who joins late joins the calendar
      // where it is today and plays the rounds that are left. قرار محمد
      // (٢٤ ديسمبر ٢٠٢٦): مابيدخلش موسم جديد ولا جولة ١ — بيدخل الجولة الحالية.
      seasonStart = start ?? appNow();
      currentRound = SeasonCloud.I.roundFor(
        seasonStart!,
        prepDays: currentPrepDays,
        maxRound: leagueRounds,
      );
    } else {
      seasonStart = appNow();
      currentRound = 1;
    }
    lastPlayedDay = null;
    club = c;
    lastOfficialRound = 0;
    _publishProfile(c);
    lastTickDayNo = 0;
    results.clear();
    budget =
        Economy.aiStartingBudget +
        ((c.rating ?? 50) * Economy.aiStartingBudgetPerRating).round();
    capacityLevel = 0;
    pitchLevel = 0;
    trainingLevel = 0;
    capacityBuildDays = 0;
    pitchBuildDays = 0;
    trainingBuildDays = 0;
    lastMatchIncome = 0;
    seasonIncome = 0;
    seasonWages = 0;
    seasonSponsor = 0;
    market.clear();
    myAsks.clear();
    lastSaleNote = null;
    bought.clear();
    sold.clear();
    _buildCup();
    _initAiClubs();
    // The manager builds the eleven himself; nothing is filled in for him.
    lineup.clear();
    notifyListeners();
    _persist();
    return true;
  }

  String get uidOrEmpty {
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Which manager holds a club, if any.
  Future<String?> uidOfClub(int clubId) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('clubs')
          .doc('$clubId')
          .get();
      return snap.data()?['uid'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Spends game money from the club account. False when the balance is short.
  bool spendGameMoney(int amount) {
    if (budget < amount) return false;
    budget -= amount;
    notifyListeners();
    _persist();
    return true;
  }

  /// آخر تقييم بورد مسجل، عشان ما يتكررش نفس الحدث كل جولة.
  int? _lastBoardScore;

  /// سجل النادي: مباريات، انتقالات، تطوير، إنجازات — للموسم الحالي
  /// والموسمين اللي فاتوا كحد أقصى (قرار ٢٢ ديسمبر).
  final List<ClubEvent> clubEvents = [];

  static const int clubEventSeasons = 3;

  /// رقم مختصر للعرض في السجل: ١٢٠٠٠٠ ← «120 ألف».
  String _money(int v) {
    if (v >= 1000000) {
      final m = v / 1000000;
      return '${m == m.roundToDouble() ? m.round() : m.toStringAsFixed(1)} مليون';
    }
    if (v >= 1000) return '${(v / 1000).round()} ألف';
    return '$v';
  }

  void logClubEvent(String kind, String ar, String en) {
    clubEvents.insert(
      0,
      ClubEvent(
        season: seasonNumber,
        day: todayKey,
        kind: kind,
        ar: ar,
        en: en,
      ),
    );
    // امسح أي حدث أقدم من الموسمين اللي فاتوا
    clubEvents.removeWhere((e) => e.season < seasonNumber - (clubEventSeasons - 1));
  }

  /// التمريرات الحاسمة لكل لاعب (مشتقة من نتيجة الماتش، مش مدخل للمحرك).
  final Map<String, int> playerAssists = {};

  /// The club's own matches, in the order they were played.
  List<({int round, MatchResult result})> myPlayedMatches() {
    final me = club?.id;
    if (me == null) return const [];
    final out = <({int round, MatchResult result})>[];
    for (final f in schedule) {
      if (f.homeId != me && f.awayId != me) continue;
      final r = results[f.id];
      if (r == null) continue;
      out.add((round: f.round, result: r));
    }
    out.sort((a, b) => a.round.compareTo(b.round));
    return out;
  }

  int _scoredByMe(MatchResult r) {
    final me = club?.id;
    if (me == null) return 0;
    return r.homeId == me ? r.homeGoals : r.awayGoals;
  }

  int _concededByMe(MatchResult r) {
    final me = club?.id;
    if (me == null) return 0;
    return r.homeId == me ? r.awayGoals : r.homeGoals;
  }

  /// The run of matches at the end of the list where [ok] held.
  int _currentRun(bool Function(MatchResult) ok) {
    var run = 0;
    for (final m in myPlayedMatches().reversed) {
      if (!ok(m.result)) break;
      run++;
    }
    return run;
  }

  /// The longest such run anywhere in the season.
  int _bestRun(bool Function(MatchResult) ok) {
    var run = 0;
    var best = 0;
    for (final m in myPlayedMatches()) {
      if (ok(m.result)) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best;
  }

  /// Matches in a row without conceding: the current run and the season's best.
  int get cleanSheetStreak =>
      _currentRun((r) => _concededByMe(r) == 0);
  int get bestCleanSheetStreak =>
      _bestRun((r) => _concededByMe(r) == 0);

  /// Matches in a row with at least one goal scored.
  int get scoringStreak => _currentRun((r) => _scoredByMe(r) > 0);
  int get bestScoringStreak => _bestRun((r) => _scoredByMe(r) > 0);

  /// The men who scored, in order of goals, with the run each one is on.
  ///
  /// Everything here is worked out from the matches that were played, so it
  /// can never disagree with the results or the scorers list.
  List<PlayerStreak> get streaks {
    final me = club?.id;
    if (me == null) return const [];
    final goals = <String, int>{};
    final run = <String, int>{};
    final best = <String, int>{};
    for (final m in myPlayedMatches()) {
      final today = <String>{};
      for (final ev in m.result.events) {
        if (ev.type != 'goal') continue;
        if (ev.clubId != me) continue;
        final id = ev.playerId;
        if (id == null || id.isEmpty) continue;
        today.add(id);
        goals[id] = (goals[id] ?? 0) + 1;
      }
      for (final id in goals.keys.toList()) {
        if (today.contains(id)) {
          final next = (run[id] ?? 0) + 1;
          run[id] = next;
          if (next > (best[id] ?? 0)) best[id] = next;
        } else {
          run[id] = 0;
        }
      }
    }
    final out = [
      for (final id in goals.keys)
        PlayerStreak(
          playerId: id,
          goals: goals[id] ?? 0,
          current: run[id] ?? 0,
          best: best[id] ?? 0,
        ),
    ];
    out.sort((a, b) {
      final byRun = b.current.compareTo(a.current);
      if (byRun != 0) return byRun;
      final byBest = b.best.compareTo(a.best);
      if (byBest != 0) return byBest;
      final byGoals = b.goals.compareTo(a.goals);
      if (byGoals != 0) return byGoals;
      return a.playerId.compareTo(b.playerId);
    });
    return out;
  }

  /// The best passers, most assists first. Same numbers the assists screen
  /// shows, ready to sit beside the streaks.
  List<({String playerId, int assists})> get assistLeaders {
    final rows = [
      for (final e in playerAssists.entries)
        if (e.value > 0) (playerId: e.key, assists: e.value),
    ];
    rows.sort((a, b) {
      final byAssists = b.assists.compareTo(a.assists);
      if (byAssists != 0) return byAssists;
      return a.playerId.compareTo(b.playerId);
    });
    return rows;
  }

  /// The deals this club has done, newest first, kept for the paper. The same
  /// facts the club log carries, but with the numbers still separate so a
  /// headline can be built from them without reading a sentence back.
  final List<TransferDeal> recentDeals = [];
  static const int recentDealCap = 20;

  void _logDeal({
    required String playerId,
    required int amount,
    required int fromClubId,
    required int toClubId,
  }) {
    recentDeals.insert(
      0,
      TransferDeal(
        playerId: playerId,
        amount: amount,
        fromClubId: fromClubId,
        toClubId: toClubId,
        round: currentRound,
      ),
    );
    if (recentDeals.length > recentDealCap) {
      recentDeals.removeRange(recentDealCap, recentDeals.length);
    }
  }

  /// One club's record at home or away: played, won, drawn, lost, goals.
  ClubRecord record({required bool home}) {
    final me = club?.id;
    var played = 0;
    var won = 0;
    var drawn = 0;
    var lost = 0;
    var goalsFor = 0;
    var goalsAgainst = 0;
    if (me == null) {
      return const ClubRecord();
    }
    for (final f in schedule) {
      final isHome = f.homeId == me;
      if (f.homeId != me && f.awayId != me) continue;
      if (isHome != home) continue;
      final r = results[f.id];
      if (r == null) continue;
      final mine = isHome ? r.homeGoals : r.awayGoals;
      final theirs = isHome ? r.awayGoals : r.homeGoals;
      played++;
      goalsFor += mine;
      goalsAgainst += theirs;
      if (mine > theirs) {
        won++;
      } else if (mine == theirs) {
        drawn++;
      } else {
        lost++;
      }
    }
    return ClubRecord(
      played: played,
      won: won,
      drawn: drawn,
      lost: lost,
      goalsFor: goalsFor,
      goalsAgainst: goalsAgainst,
    );
  }

  /// What the numbers cards show, all of it read from the season itself.
  SeasonNumbers get seasonNumbers {
    final home = record(home: true);
    final away = record(home: false);
    var cards = 0;
    for (final id in playerYellows.keys) {
      cards += playerYellows[id] ?? 0;
    }
    for (final id in playerReds.keys) {
      cards += playerReds[id] ?? 0;
    }
    var fees = 0;
    var deals = 0;
    for (final d in recentDeals) {
      fees += d.amount;
      deals++;
    }
    final matches = home.played + away.played;
    final goals = home.goalsFor + away.goalsFor;
    return SeasonNumbers(
      transferLimit: maxAsks,
      squadLimit: maxSquad,
      availableMoney: availableMoney,
      reservedMoney: reservedMoney,
      deals: deals,
      averageTransferFee: deals == 0 ? 0 : (fees / deals).round(),
      matches: matches,
      goals: goals,
      goalsAgainst: home.goalsAgainst + away.goalsAgainst,
      cards: cards,
      home: home,
      away: away,
      goalsPerMatch: matches == 0 ? 0 : goals / matches,
    );
  }

  /// Every match the league has played, with the events that carry a man's
  /// name: goals and cards. This is what the league-wide numbers are read from.
  List<PlayedMatch> get leagueMatches {
    final out = <PlayedMatch>[];
    for (final f in schedule) {
      final r = results[f.id];
      if (r == null) continue;
      out.add(
        PlayedMatch(
          round: f.round,
          homeId: r.homeId,
          awayId: r.awayId,
          homeGoals: r.homeGoals,
          awayGoals: r.awayGoals,
          notes: [
            for (final ev in r.events)
              if (ev.type == 'goal' ||
                  ev.type == 'card' ||
                  ev.type == 'red')
                MatchNote(
                  type: ev.type == 'card'
                      ? 'yellow'
                      : (ev.type == 'red' ? 'red' : 'goal'),
                  clubId: ev.clubId ?? -1,
                  playerId: ev.playerId,
                ),
          ],
        ),
      );
    }
    out.sort((a, b) => a.round.compareTo(b.round));
    return out;
  }

  /// Every club's own numbers: points, goals, cards, the runs it is on, its
  /// squad value and the man who scores its goals.
  List<ClubNumbers> get leagueClubs {
    final sizes = <int, int>{};
    final values = <int, int>{};
    for (final c in clubs) {
      sizes[c.id] = c.players.length;
      var v = 0;
      for (final p in c.players) {
        v += marketValue(p);
      }
      values[c.id] = v;
    }
    return clubNumbers(
      leagueMatches,
      squadSize: sizes,
      squadValue: values,
    );
  }

  /// The league as one line: matches, goals, cards, home and away wins, and
  /// the deals this club has on record.
  LeagueNumbers get leagueTotals {
    var spent = 0;
    for (final d in recentDeals) {
      spent += d.amount;
    }
    return leagueNumbersOf(
      leagueMatches,
      transfers: recentDeals.length,
      moneySpent: spent,
    );
  }

  /// The best attackers: goals for the whole league, assists where the game
  /// keeps them (this club's players only — [ForwardLine.assistsKnown]).
  List<ForwardLine> get bestForwards =>
      bestForwardsOf(leagueMatches, assists: playerAssists);

  /// The manager of each club, as far as the game knows it: this club's
  /// manager is the name the owner chose, and every other club is managed by
  /// the game itself, so its row carries no name.
  List<({int clubId, String managerAr, String managerEn})> get managerRows => [
    for (final c in clubs)
      (
        clubId: c.id,
        managerAr: c.id == club?.id ? managerTitle(true) : '',
        managerEn: c.id == club?.id ? managerTitle(false) : '',
      ),
  ];

  /// The league's top hundred scorers.
  List<ScorerLine> get leagueTopScorers => topScorers(leagueMatches);

  /// The league's most-booked players.
  List<BookedLine> get leagueTopBooked => topBooked(leagueMatches);

  /// The marks of the season: biggest win, wildest match, longest run without
  /// conceding, and the man on top of the scorers.
  List<LeagueMark> get leagueMarks => leagueMarksOf(leagueMatches);

  // ---- leaving the club ----

  /// True once the manager has walked out. The season carries on without him:
  /// the league is not reset, and there is no other club to take in the same
  /// season — clubs are one per manager and seasons come one at a time.
  bool resigned = false;

  /// Whether this manager still has a club to run.
  bool get hasClub => club != null && !resigned;

  /// What the screen shows once he has gone: the club he left, by its name.
  String resignedClubTitle(bool arabic) {
    final c = club;
    if (c == null) return arabic ? 'النادي' : 'Club';
    return arabic ? c.ar : c.en;
  }

  /// Leaves the club. Everything that was his to run stops: no lineup, no
  /// training, no numbers on other clubs' players. The league itself is not
  /// touched.
  String? resign() {
    final me = club;
    if (me == null) return 'NO_CLUB';
    if (resigned) return 'ALREADY';
    for (var i = 0; i < offers.length; i++) {
      final o = offers[i];
      if (o.status != OfferStatus.open) continue;
      offers[i] = o.copyWith(status: OfferStatus.withdrawn);
    }
    lineup.clear();
    for (var i = 0; i < sessions.length; i++) {
      sessions[i] = null;
    }
    myAsks.clear();
    resigned = true;
    notifyListeners();
    _persist();
    return null;
  }

  // ---- the president's word before the next match ----

  /// What the president says, each line tied to a fact the game holds. A
  /// clean bill of health produces no line about injuries, and no line ever
  /// carries a number the state does not have.
  List<BoardAdvice> get boardAdviceLines {
    final me = club;
    if (me == null) return const [];
    final f = myFixture;
    String? foeAr;
    String? foeEn;
    int? foeRank;
    var home = false;
    if (f != null) {
      final foeId = f.homeId == me.id ? f.awayId : f.homeId;
      final foe = clubById(foeId);
      foeAr = foe?.ar;
      foeEn = foe?.en;
      home = f.homeId == me.id;
      final rows = table;
      final at = rows.indexWhere((r) => r.clubId == foeId);
      if (at >= 0) foeRank = at + 1;
    }
    // Where the squad is thin: a line for a group with nobody in it.
    final short = <String>[];
    for (final grp in const ['GK', 'DEF', 'MID', 'FWD']) {
      if (me.players.any((p) => p.grp == grp)) continue;
      short.add(switch (grp) {
        'GK' => 'حراسة المرمى',
        'DEF' => 'الدفاع',
        'MID' => 'الوسط',
        _ => 'الهجوم',
      });
    }
    var injured = 0;
    for (final p in me.players) {
      if ((injuryDays[p.id] ?? 0) > 0) injured++;
    }
    var suspended = 0;
    for (final p in me.players) {
      if ((banDays[p.id] ?? 0) > 0) suspended++;
    }
    int? lowest;
    for (final p in me.players) {
      final v = fitness[p.id];
      if (v == null) continue;
      if (lowest == null || v < lowest) lowest = v;
    }
    final rows = table;
    final at = rows.indexWhere((r) => r.clubId == me.id);
    return boardAdvice(
      BoardInput(
        nextRound: f?.round,
        opponentAr: foeAr,
        opponentEn: foeEn,
        atHome: f == null ? null : home,
        opponentPosition: foeRank,
        starters: startingXI.length,
        squadSize: me.players.length,
        shortPositions: short,
        availableMoney: availableMoney,
        reservedMoney: reservedMoney,
        injured: injured,
        suspended: suspended,
        lowestFitness: lowest,
        campActive: campActive,
        position: at >= 0 ? at + 1 : 0,
        clubsInLeague: rows.length,
        points: at >= 0 ? rows[at].points : 0,
      ),
    );
  }

  // ---- the league chat ----

  /// What managers have said to each other, oldest first. Only real messages:
  /// the game never writes in here.
  final List<LeagueMessage> leagueChat = [];
  bool chatLoading = false;
  String? chatError;

  /// Reads the room. Nothing is invented to fill it.
  Future<void> loadLeagueChat() async {
    if (!firebaseReady) return;
    final uid = _offerUid();
    if (uid == null) return;
    chatLoading = true;
    notifyListeners();
    try {
      final rows = await gameRepo.leagueChat(seasonId: seasonId);
      final loaded = <LeagueMessage>[];
      for (final row in rows) {
        final id = '${row['id'] ?? ''}';
        if (id.isEmpty) continue;
        final msg = LeagueMessage.fromJson(id, {
          ...row,
          'at': row['at_ms'],
        });
        if (msg != null) loaded.add(msg);
      }
      leagueChat
        ..clear()
        ..addAll(loaded.reversed);
      chatError = null;
    } catch (_) {
      chatError = 'CHAT_UNREADABLE';
    }
    chatLoading = false;
    notifyListeners();
  }

  /// Says one line in the league chat. Empty and over-long messages are
  /// refused before anything is written.
  Future<String?> sendLeagueMessage(String text) async {
    final refusal = chatRefusal(text);
    if (refusal != null) return refusal;
    final me = club;
    if (me == null) return 'GONE';
    final trimmed = text.trim();
    final uid = _offerUid();
    if (!firebaseReady || uid == null) return 'OFFLINE';
    final ok = await gameRepo.sendLeagueMessage(
      seasonId: seasonId,
      uid: uid,
      clubId: me.id,
      managerAr: managerTitle(true),
      managerEn: managerTitle(false),
      text: trimmed,
    );
    if (!ok) return 'FAILED';
    await loadLeagueChat();
    return null;
  }

  /// The league paper, built from the season's own numbers.
  List<NewsItem> get leagueNews {
    final played = <int>[];
    for (final f in schedule) {
      if (!results.containsKey(f.id)) continue;
      played.add(f.round);
    }
    played.sort();
    final lastRound = played.isEmpty ? null : played.last;
    final scores = <NewsScore>[];
    if (lastRound != null) {
      for (final f in schedule) {
        if (f.round != lastRound) continue;
        final r = results[f.id];
        if (r == null) continue;
        scores.add(
          NewsScore(
            homeId: r.homeId,
            awayId: r.awayId,
            homeGoals: r.homeGoals,
            awayGoals: r.awayGoals,
          ),
        );
      }
    }
    NewsPlayer named(String id, int value) {
      final p = playerById(id);
      return NewsPlayer(
        nameAr: p?.ar ?? '',
        nameEn: p?.en ?? '',
        value: value,
      );
    }

    final scorerRows = [
      for (final e in playerGoals.entries)
        if (e.value > 0) named(e.key, e.value),
    ]..sort((a, b) => b.value.compareTo(a.value));
    final assistRows = [
      for (final e in playerAssists.entries)
        if (e.value > 0) named(e.key, e.value),
    ]..sort((a, b) => b.value.compareTo(a.value));
    final runRows = [
      for (final x in streaks)
        if (x.current > 0) named(x.playerId, x.current),
    ]..sort((a, b) => b.value.compareTo(a.value));

    final dealRows = <NewsDeal>[];
    for (final d in recentDeals) {
      final p = playerById(d.playerId);
      final from = clubById(d.fromClubId);
      final to = clubById(d.toClubId);
      if (p == null || from == null || to == null) continue;
      dealRows.add(
        NewsDeal(
          playerAr: p.ar,
          playerEn: p.en,
          amount: d.amount,
          fromAr: from.ar,
          fromEn: from.en,
          toAr: to.ar,
          toEn: to.en,
        ),
      );
    }

    return leagueNewsFrom(
      round: lastRound,
      scores: scores,
      table: [
        for (final row in table)
          NewsRow(clubId: row.clubId, points: row.points, played: row.played),
      ],
      scorers: scorerRows,
      assists: assistRows,
      runOfGoals: runRows,
      cleanSheetRun: cleanSheetStreak,
      deals: dealRows,
      clubName: (id, arabic) {
        final c = clubById(id);
        if (c == null) return '';
        return arabic ? c.ar : c.en;
      },
      cupRound: cupRound,
      cupChampionId: cupChampionId,
    );
  }

  /// صاحب التمريرة الحاسمة لهدف [scorerId]: زميل في نفس الفريق، بوزن
  /// حسب المركز (صناعة اللعب والوسط أكتر) والتقييم. ثابت لكل ماتش.
  String? _assistFor(MatchResult res, String scorerId) {
    final xi = startingXI;
    if (xi.length < 2) return null;
    final scorer = xi.where((p) => p.id == scorerId).firstOrNull;
    if (scorer == null) return null;
    final candidates = xi.where((p) => p.id != scorerId).toList();
    if (candidates.isEmpty) return null;
    final r = Random(res.homeGoals * 97 +
        res.awayGoals * 31 +
        currentRound * 13 +
        scorerId.hashCode);
    final weights = <int>[];
    for (final p in candidates) {
      final grp = p.grp;
      final base = switch (grp) {
        'MID' => 3,
        'FWD' => 2,
        'DEF' => 1,
        _ => 0,
      };
      weights.add(base * 2 + (p.rating ?? 50) ~/ 20);
    }
    final total = weights.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return null;
    var pick = r.nextInt(total);
    for (var i = 0; i < candidates.length; i++) {
      pick -= weights[i];
      if (pick < 0) return candidates[i].id;
    }
    return candidates.last.id;
  }

  /// جولات متصلة على قمة الجدول (قرار ٢٢ ديسمبر: مهمة «قمة الجدول» = ٣ متصلة).
  int topStreak = 0;

  /// عدد مرات الحماية والمعسكر في الموسم (٦ لكل واحد — مصدر OSM).
  int protectionUsed = 0;
  int campUsed = 0;

  /// The round the manager paid for protection in.
  int? protectionRound;

  bool get protectionActive => protectionRound == currentRound;

  void applyProtection(int round) {
    if (protectionUsed >= Scouting.perSeasonLimit) return;
    protectionRound = round;
    protectionUsed++;
    notifyListeners();
    _persist();
  }

  /// The camp the manager paid for this round.
  int? campRound;

  /// Sends the squad to camp for this round, paid from the club account.
  String? startCamp() {
    if (campActive) return 'ON';
    if (campUsed >= Scouting.perSeasonLimit) return 'LIMIT';
    if (budget < campPriceNow) return 'MONEY';
    budget -= campPriceNow;
    applyCamp(currentRound);
    return null;
  }

  void applyCamp(int round) {
    campRound = round;
    campUsed++;
    notifyListeners();
    _persist();
  }

  bool get campActive => campRound == currentRound;

  String? _uid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  /// Publishes this manager's display name and club so the other managers can
  /// be told somebody new joined. Only the display name and the club are
  /// written — never the email.
  Future<void> _publishProfile(Club c) async {
    if (!firebaseReady) return;
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return;
    }
    if (uid == null) return;
    await gameRepo.publishProfile(
      uid,
      displayName: user?.name ?? '',
      clubId: c.id,
    );
  }

  ManagersWatcher? _managers;

  /// Starts listening for managers who sign up and pick a club after this
  /// device last looked. One notice per new manager.
  void watchNewManagers() {
    if (!firebaseReady) return;
    _managers ??= ManagersWatcher(
      onNew: (name, clubId) {
        final c = clubById(clubId);
        Notifications.I.push(
          GameNotices.newManager(name, c?.ar ?? '', c?.en ?? ''),
        );
      },
    );
    _managers!.start();
  }

  /// Seven on the bench: a goalkeeper first, then the best of the rest.
  List<PlayerPick> benchFor(Club c, {required bool human}) {
    final xi = human
        ? startingXI.map((p) => p.id).toSet()
        : c.byRating.take(11).map((p) => p.id).toSet();
    final rest = c.players.where((p) => !xi.contains(p.id)).toList()
      ..sort((a, b) => effectiveRating(b).compareTo(effectiveRating(a)));
    final out = <Player>[];
    final keepers = rest.where((p) => p.grp == 'GK').toList();
    if (keepers.isNotEmpty) out.add(keepers.first);
    for (final p in rest) {
      if (out.length >= 7) break;
      if (out.any((x) => x.id == p.id)) continue;
      out.add(p);
    }
    return out
        .map(
          (p) =>
              PlayerPick(p.id, p.ar, p.en, p.grp, effectiveRating(p).round()),
        )
        .toList();
  }

  /// The bench as full players, for the lineup screen: same seven, same order,
  /// with the photo, position and market value the manager picks from.
  List<Player> benchPlayersFor(Club c) {
    final picks = benchFor(c, human: true);
    final out = <Player>[];
    for (final pk in picks) {
      for (final p in c.players) {
        if (p.id == pk.id) {
          out.add(p);
          break;
        }
      }
    }
    return out;
  }

  /// From kick off until the manager has watched the match, the tactics and
  /// the eleven are closed: the match is already being played.
  bool matchWatched = false;

  /// Kick-off has passed and the round has not been played yet: the sheet is
  /// in, the manager can no longer change his eleven or his tactics.
  /// A locked lineup means one thing only: the round's kick-off has passed and
  /// the manager has not watched the match yet. Preparation days never lock
  /// anything — somebody who just signed is free to set everything
  /// (محمد، ٢٨ ديسمبر ٢٠٢٦: «يعني إيه أصلًا تكون مقفولة وأنا لسه مسجل»).
  bool get lineupLocked {
    if (seasonDay <= currentPrepDays) return false;
    if (!matchDue) return false;
    return !matchWatched;
  }

  bool get settingsLocked => lineupLocked;

  void markMatchWatched() {
    if (!matchWatched) {
      matchWatched = true;
      notifyListeners();
    }
  }

  static const Map<String, List<String>> _rolePrefs = {
    'GK': ['Goalkeeper'],
    'LB': ['Left-Back'],
    'LWB': ['Left-Back', 'Left Winger'],
    'RB': ['Right-Back'],
    'RWB': ['Right-Back', 'Right Winger'],
    'CB': ['Centre-Back', 'Defensive Midfield'],
    'DM': ['Defensive Midfield', 'Central Midfield'],
    'CM': ['Central Midfield', 'Defensive Midfield', 'Attacking Midfield'],
    'LM': ['Left Winger', 'Left-Back'],
    'RM': ['Right Winger', 'Right-Back'],
    'AML': ['Left Winger', 'Attacking Midfield'],
    'AMR': ['Right Winger', 'Attacking Midfield'],
    'AMC': ['Attacking Midfield', 'Central Midfield'],
    'AM': ['Attacking Midfield', 'Central Midfield'],
    'LW': ['Left Winger', 'Centre-Forward'],
    'RW': ['Right Winger', 'Centre-Forward'],
    'ST': ['Centre-Forward'],
    'P': [],
  };

  static const Map<String, int> _lineOf = {
    'GK': 0,
    'DEF': 1,
    'MID': 2,
    'FWD': 3,
  };

  /// Is this player standing in the exact role the slot asks for?
  bool _exactRole(Slot slot, Player p) {
    final prefs = _rolePrefs[slot.labelEn] ?? const <String>[];
    return prefs.isNotEmpty && prefs.first == p.pos;
  }

  /// Rating points the team loses for one player standing out of position.
  /// Same line but another role -1.5, next line -3.0, two lines away -5.0, and
  /// anybody in goal who is not a goalkeeper (or the other way round) -8.0.
  double slotPenalty(Slot slot, Player p) {
    final slotLine = _lineOf[slot.group] ?? 2;
    final playerLine = _lineOf[p.grp] ?? 2;
    if (slotLine == 0 || playerLine == 0) {
      return slotLine == playerLine ? 0 : 8.0;
    }
    final gap = (slotLine - playerLine).abs();
    if (gap == 0) return _exactRole(slot, p) ? 0 : 1.5;
    return gap == 1 ? 3.0 : 5.0;
  }

  /// The whole eleven added up. Subtracted from both the attack and the
  /// defence before the goal rate is worked out.
  double get lineupPenalty {
    var total = 0.0;
    for (final slot in slots) {
      final p = playerIn(slot.key);
      if (p == null) continue;
      total += slotPenalty(slot, p);
    }
    return total;
  }

  /// Every player standing out of place, in the manager's words.
  List<String> get outOfPlace {
    final out = <String>[];
    for (final slot in slots) {
      final p = playerIn(slot.key);
      if (p == null) continue;
      final pen = slotPenalty(slot, p);
      if (pen == 0) continue;
      out.add(
        '${p.ar} (${p.posAr}) في مركز ${slot.labelAr} — خصم \u2066${pen.toStringAsFixed(1)}\u2069',
      );
    }
    return out;
  }

  /// What the manager sees before kick off.
  List<String> get lineupWarnings {
    final list = outOfPlace;
    if (list.isEmpty) return const <String>[];
    final total = lineupPenalty;
    return [
      ...list,
      'إجمالي النقص في قوة الفريق: خصم \u2066${total.toStringAsFixed(1)}\u2069',
    ];
  }

  double _roleScore(Slot slot, Player p) {
    var score = (p.rating ?? 50).toDouble();
    final prefs = _rolePrefs[slot.labelEn] ?? const <String>[];
    final idx = prefs.indexOf(p.pos);
    if (idx == 0) score += 14;
    if (idx == 1) score += 7;
    if (idx > 1) score += 3;
    return score;
  }

  /// Fills every slot with the best unused player for that role.
  Map<String, String> defaultLineup(Club c) {
    final out = <String, String>{};
    final used = <String>{};
    for (final slot in slots) {
      final pool = c
          .ofGroup(slot.group)
          .where((p) => !used.contains(p.id))
          .toList();
      if (pool.isEmpty) continue;
      pool.sort((a, b) => _roleScore(slot, b).compareTo(_roleScore(slot, a)));
      out[slot.key] = pool.first.id;
      used.add(pool.first.id);
    }
    return out;
  }

  /// Fills any slot that has no player with the best free player of that
  /// slot's group. Keeps an existing pick when the slot already has one.
  void fillEmptySlots() {
    final c = club;
    if (c == null) return;
    final used = lineup.values.toSet();
    for (final slot in slots) {
      if (lineup[slot.key] != null) continue;
      final pool = c
          .ofGroup(slot.group)
          .where((p) => !used.contains(p.id))
          .toList();
      if (pool.isEmpty) continue;
      pool.sort((a, b) => _roleScore(slot, b).compareTo(_roleScore(slot, a)));
      lineup[slot.key] = pool.first.id;
      used.add(pool.first.id);
    }
  }

  /// Drops lineup picks whose slot does not exist in the current formation.
  /// The «ملء تلقائي» button: every empty slot gets the best unused player
  /// whose own position is the one the slot asks for. Only when no such
  /// player is left does it fall back to the best player of that line.
  /// Players the manager placed by hand are never moved.
  void fillLineupByPosition() {
    final c = club;
    if (c == null) return;
    final used = lineup.values.toSet();
    for (final slot in slots) {
      if (lineup[slot.key] != null) continue;
      final prefs = _rolePrefs[slot.labelEn] ?? const <String>[];
      final exact =
          c.players
              .where(
                (p) =>
                    !used.contains(p.id) &&
                    p.grp == slot.group &&
                    prefs.isNotEmpty &&
                    prefs.first == p.pos,
              )
              .toList()
            ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      final pool = exact.isNotEmpty
          ? exact
          : (c.players
                .where((p) => !used.contains(p.id) && p.grp == slot.group)
                .toList()
              ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0)));
      if (pool.isEmpty) continue;
      lineup[slot.key] = pool.first.id;
      used.add(pool.first.id);
    }
    notifyListeners();
    _persist();
  }

  /// A match needs eleven men on the pitch.
  bool get lineupComplete => startingXI.length == 11;

  int get emptySlotsCount => slots.where((x) => lineup[x.key] == null).length;

  void pruneLineup() {
    final valid = slots.map((x) => x.key).toSet();
    lineup.removeWhere((k, v) => !valid.contains(k));
  }

  void setFormation(String code) {
    if (code == formationCode) return;
    final picked = lineup.values.toList();
    formationCode = code;
    lineup.clear();
    final c = club;
    if (c == null) {
      notifyListeners();
      return;
    }
    // The same men move into the new shape, each to a slot of his own line.
    // Nobody new is added: empty slots stay empty until the manager fills them.
    final used = <String>{};
    for (final id in picked) {
      if (used.contains(id)) continue;
      final p = c.players.where((x) => x.id == id).toList();
      if (p.isEmpty) continue;
      Slot? target;
      for (final slot in slots) {
        if (lineup[slot.key] != null) continue;
        if (slot.group == p.first.grp) {
          target = slot;
          break;
        }
      }
      if (target == null) continue;
      lineup[target.key] = id;
      used.add(id);
    }
    notifyListeners();
    _persist();
  }

  /// The plan and the style are one setting: picking it here or on the plan
  /// screen writes the same field, so the two can never disagree.
  void setStyle(String id) {
    if (!gamePlans.any((p) => p.id == id)) return;
    plan = id;
    notifyListeners();
    _persist();
  }

  Player? playerIn(String slotKey) {
    final id = lineup[slotKey];
    if (id == null) return null;
    for (final p in club?.players ?? const <Player>[]) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Replaces injured or suspended picks with the best available player of
  /// the same line, so the eleven on the pitch can always play.
  void ensureAvailableLineup() {
    final c = club;
    if (c == null) return;
    final used = lineup.values.toSet();
    for (final slot in slots) {
      final id = lineup[slot.key];
      if (id != null && available(id)) continue;
      final pool = c
          .ofGroup(slot.group)
          .where((p) => available(p.id) && !used.contains(p.id))
          .toList();
      if (pool.isEmpty) continue;
      pool.sort((a, b) => effectiveRating(b).compareTo(effectiveRating(a)));
      lineup[slot.key] = pool.first.id;
      used.add(pool.first.id);
    }
  }

  List<Player> get startingXI {
    // A player shows up once, even if a saved lineup left him in two slots.
    final out = <Player>[];
    final seen = <String>{};
    for (final s in slots) {
      final p = playerIn(s.key);
      if (p == null) continue;
      if (!seen.add(p.id)) continue;
      out.add(p);
    }
    return out;
  }

  /// One player, one slot. Keeps the first slot that holds him and clears the
  /// rest, so no lineup — saved, filled or restored — can carry a duplicate.
  void dedupeLineup() {
    final seen = <String>{};
    var changed = false;
    for (final slot in slots) {
      final id = lineup[slot.key];
      if (id == null) continue;
      if (seen.add(id)) continue;
      lineup.remove(slot.key);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  double get xiAverage {
    final xi = startingXI;
    if (xi.isEmpty) return 0;
    var sum = 0;
    for (final p in xi) {
      sum += p.rating ?? 0;
    }
    return sum / xi.length;
  }

  void swapSlots(String fromKey, String toKey) {
    if (fromKey == toKey) return;
    final a = lineup[fromKey];
    final b = lineup[toKey];
    if (b == null) {
      lineup.remove(fromKey);
    } else {
      lineup[fromKey] = b;
    }
    if (a == null) {
      lineup.remove(toKey);
    } else {
      lineup[toKey] = a;
    }
    notifyListeners();
    _persist();
  }

  void setSlot(String slotKey, String playerId) {
    // He can only be in one place: drop him from wherever else he stood.
    for (final key in lineup.keys.toList()) {
      if (key != slotKey && lineup[key] == playerId) lineup.remove(key);
    }
    lineup[slotKey] = playerId;
    notifyListeners();
    _persist();
  }

  void setTactic(String t) {
    tactic = t;
    notifyListeners();
    _persist();
  }

  void setPress(String p) {
    press = p;
    notifyListeners();
    _persist();
  }
}

/// A club's record in one half of the fixture list: home or away.
class ClubRecord {
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  const ClubRecord({
    this.played = 0,
    this.won = 0,
    this.drawn = 0,
    this.lost = 0,
    this.goalsFor = 0,
    this.goalsAgainst = 0,
  });
  int get points => won * 3 + drawn;
  int get goalDifference => goalsFor - goalsAgainst;
}

/// Everything the numbers cards show, in one place.
class SeasonNumbers {
  final int transferLimit;
  final int squadLimit;
  final int availableMoney;
  final int reservedMoney;
  final int deals;
  final int averageTransferFee;
  final int matches;
  final int goals;
  final int goalsAgainst;
  final int cards;
  final ClubRecord home;
  final ClubRecord away;
  final double goalsPerMatch;
  const SeasonNumbers({
    required this.transferLimit,
    required this.squadLimit,
    required this.availableMoney,
    required this.reservedMoney,
    required this.deals,
    required this.averageTransferFee,
    required this.matches,
    required this.goals,
    required this.goalsAgainst,
    required this.cards,
    required this.home,
    required this.away,
    required this.goalsPerMatch,
  });
}

/// One deal, with its numbers still separate so a headline can be built from
/// it without reading a sentence back.
class TransferDeal {
  final String playerId;
  final int amount;
  final int fromClubId;
  final int toClubId;
  final int round;
  const TransferDeal({
    required this.playerId,
    required this.amount,
    required this.fromClubId,
    required this.toClubId,
    required this.round,
  });

  String encode() => '$playerId|$amount|$fromClubId|$toClubId|$round';

  static TransferDeal? decode(String raw) {
    final p = raw.split('|');
    if (p.length < 5) return null;
    final amount = int.tryParse(p[1]);
    final from = int.tryParse(p[2]);
    final to = int.tryParse(p[3]);
    final round = int.tryParse(p[4]) ?? 0;
    if (amount == null || from == null || to == null) return null;
    return TransferDeal(
      playerId: p[0],
      amount: amount,
      fromClubId: from,
      toClubId: to,
      round: round,
    );
  }
}

/// A scoring run: goals, the run he is on, and the longest run this season.
class PlayerStreak {
  final String playerId;
  final int goals;
  final int current;
  final int best;
  const PlayerStreak({
    required this.playerId,
    required this.goals,
    required this.current,
    required this.best,
  });
}

class Listing {
  final String playerId;
  final int clubId;
  final int price;
  int daysLeft;
  Listing(this.playerId, this.clubId, this.price, this.daysLeft);

  String encode() => '$playerId|$clubId|$price|$daysLeft';

  static Listing? decode(String raw) {
    final p = raw.split('|');
    if (p.length < 4) return null;
    final price = int.tryParse(p[2]);
    final days = int.tryParse(p[3]);
    if (price == null || days == null) return null;
    return Listing(p[0], int.tryParse(p[1]) ?? 0, price, days);
  }
}

/// One coach working with one player. The end time is stored, so a session
/// finishes on its own clock whether the app was open or not.
class TrainingSession {
  final int slot;
  final String coach; // GK | DEF | MID | FWD | ANY
  final String playerId;
  final DateTime startedAt;
  final DateTime endsAt;
  final int cost;
  final int points;
  bool settled;
  bool claimed;
  bool gainedRating;

  TrainingSession({
    required this.slot,
    required this.coach,
    required this.playerId,
    required this.startedAt,
    required this.endsAt,
    required this.cost,
    required this.points,
    this.settled = false,
    this.claimed = false,
    this.gainedRating = false,
  });

  String encode() => [
    slot,
    coach,
    playerId,
    startedAt.millisecondsSinceEpoch,
    endsAt.millisecondsSinceEpoch,
    cost,
    points,
    settled ? 1 : 0,
    claimed ? 1 : 0,
    gainedRating ? 1 : 0,
  ].join('|');

  static TrainingSession? decode(String raw) {
    final p = raw.split('|');
    if (p.length < 7) return null;
    final slot = int.tryParse(p[0]);
    final start = int.tryParse(p[3]);
    final end = int.tryParse(p[4]);
    if (slot == null || start == null || end == null) return null;
    return TrainingSession(
      slot: slot,
      coach: p[1],
      playerId: p[2],
      startedAt: DateTime.fromMillisecondsSinceEpoch(start),
      endsAt: DateTime.fromMillisecondsSinceEpoch(end),
      cost: int.tryParse(p[5]) ?? 0,
      points: int.tryParse(p[6]) ?? 0,
      settled: p.length > 7 && p[7] == '1',
      claimed: p.length > 8 && p[8] == '1',
      gainedRating: p.length > 9 && p[9] == '1',
    );
  }
}

/// A club the game runs itself: money, ground and plan, moving with the same
/// numbers the manager's own club uses.
class AiClub {
  int budget;
  int capacityLevel;
  int pitchLevel;
  int trainingLevel;
  String formation;
  String plan;
  bool inCamp;

  AiClub({
    required this.budget,
    required this.capacityLevel,
    required this.pitchLevel,
    required this.trainingLevel,
    required this.formation,
    required this.plan,
    required this.inCamp,
  });
}
