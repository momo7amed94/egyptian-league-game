import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'notifications.dart';
import 'managers.dart';
import 'season_cloud.dart';
import 'scouting.dart';
import 'dart:math';
import '../engine/engine.dart';
import '../engine/missions.dart';
import '../engine/promotion.dart';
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
  String styleId = 'balanced';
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
  final Map<String, String> specialists = {}; // captain|pens|fk|corners -> playerId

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
  static const int cupPrize = 5000000;
  bool cupPrizePaid = false;
  int lastCupPrize = 0;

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
    'دور الـ32',
    'دور الـ16',
    'ربع النهائي',
    'نصف النهائي',
    'النهائي'
  ];

  String get cupRoundNameEn {
    const en = ['Round of 32', 'Round of 16', 'Quarter-final', 'Semi-final', 'Final'];
    return cupRound >= 0 && cupRound < en.length ? en[cupRound] : '';
  }

  String get currentCupRoundName =>
      cupRound >= 0 && cupRound < _cupRoundNames.length ? _cupRoundNames[cupRound] : '';

  String cupRoundName(int r) =>
      r >= 0 && r < _cupRoundNames.length ? _cupRoundNames[r] : '';

  bool get cupDone => cupChampionId != null;

  List<CupTie> tiesForRound(int r) => cupTies.where((t) => t.round == r).toList();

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
      cupExtras.add(Club(
        id: 9001 + i,
        ar: name,
        en: name,
        players: const [],
        rating: 46 + (i % 6),
      ));
    }
  }

  void _buildCup() {
    _buildCupExtras();
    cupTies.clear();
    cupRound = 0;
    cupChampionId = null;
    cupPrizePaid = false;
    lastCupPrize = 0;
    superHomeId = null;
    superAwayId = null;
    superHomeGoals = null;
    superAwayGoals = null;
    superWinnerId = null;
    if (clubs.isEmpty) return;
    // 32 clubs: the twenty in the league plus twelve from the second division
    final seeded = [...clubs, ...cupExtras]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    var field = seeded.map((c) => c.id).toList();
    final me = club?.id;
    if (me != null && !field.contains(me)) {
      field = field.sublist(0, 31)..add(me);
    }
    for (var i = 0; i < 16; i++) {
      cupTies.add(CupTie(0, field[i], field[31 - i]));
    }
  }

  /// Cup rounds land every four league rounds.
  void _syncCup() {
    while (cupRound < 5) {
      final due = cupRound < 4 ? cupLegDays[cupRound * 2 + 1] : cupFinalDay;
      if (seasonDay < due) break;
      _simulateCupRound(cupRound);
      cupRound++;
    }
    _syncSuperCup();
  }

  void _simulateCupRound(int round) {
    final ties = tiesForRound(round);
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
    if (round < 4) {
      final winners = ties.map((t) => t.winnerId).whereType<int>().toList();
      for (var i = 0; i + 1 < winners.length; i += 2) {
        cupTies.add(CupTie(round + 1, winners[i], winners[i + 1]));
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
  int budget = 45000000;

  /// The twenty-one clubs playing this season. Starts as the official list and
  /// changes with every season: three go down, three come up.
  List<Club>? _seasonClubs;

  /// The division below: real clubs with generated squads, used for promotion.
  List<Club> divisionBelow = [];

  /// How many seasons have been played, so promotion changes but stays stable.
  int seasonNumber = 1;

  /// 2026/2027 for the first season, then the years move on.
  String get seasonLabel {
    final y = 2026 + seasonNumber - 1;
    return '$y/${y + 1}';
  }

  SeasonRollover? lastRollover;

  /// Mission ids whose reward has already been paid. Persisted; the progress
  /// itself is always recomputed from results, so it cannot drift.
  final Set<String> claimedMissions = {};

  // ---- Stadium and facilities (OSM: capacity, pitch, training ground) ----
  static const List<int> capacityCost = [1500000, 3000000, 5000000];
  static const List<int> pitchCost = [800000, 1600000, 2400000];
  static const List<int> trainingCost = [1200000, 2400000, 3600000];
  static const int seatsPerLevel = 8000;
  static const int ticketPrice = 60; // Egyptian pounds per seat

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

  int fitnessPct(String id) => fitness[id] ?? 100;
  int moralePct(String id) => morale[id] ?? 70;
  bool injured(String id) => (injuryDays[id] ?? 0) > 0;
  bool suspended(String id) => (banDays[id] ?? 0) > 0;
  bool available(String id) => !injured(id) && !suspended(id);

  /// Rating actually used by the engine: fitness and morale move it.
  double effectiveRating(Player p) {
    final base = ratingOf(p).toDouble();
    final fit = fitnessPct(p.id) / 100.0;
    final fitFactor = 0.85 + 0.15 * fit; // 60% fitness = 0.94
    final mor = moralePct(p.id) / 100.0;
    final morFactor = 0.95 + 0.10 * mor; // mood swings it +-5%
    return base * fitFactor * morFactor;
  }

  /// One day of recovery / wear after a round.
  void _tickPlayers({required bool won, required bool drew, required bool lost}) {
    final c = club;
    if (c == null) return;
    final xi = lineup.values.toSet();
    for (final p in c.players) {
      final played = xi.contains(p.id);
      // a starter spends about a third of a tank in a match and refills on
      // the days he sits out
      // one round is one day: the starters spend and recover a little, the
      // rest refill properly
      var f = fitnessPct(p.id) + 4 + (played ? -8 : 12);
      f = f.clamp(40, 100);
      fitness[p.id] = f;

      var m = moralePct(p.id);
      if (played) {
        m += won ? 6 : (drew ? 1 : -6);
      } else {
        m -= 1;
      }
      morale[p.id] = m.clamp(20, 100);

      if ((injuryDays[p.id] ?? 0) > 0) {
        injuryDays[p.id] = injuryDays[p.id]! - 1;
      }
      if ((banDays[p.id] ?? 0) > 0) {
        banDays[p.id] = banDays[p.id]! - 1;
      }
    }
  }

  /// Injuries and suspensions coming out of my own match.
  void _applyDiscipline(MatchResult res) {
    final c = club;
    if (c == null) return;
    final r = Random(res.homeGoals * 131 + res.awayGoals * 17 + currentRound);
    // fatigue-driven injuries: the lower the fitness, the higher the risk
    final hurt = <String>[];
    for (final id in lineup.values) {
      final f = fitnessPct(id);
      final risk = ((100 - f) / 100) * 0.10;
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
        } else {
          yellows[id] = y;
        }
      } else if (ev.type == 'red') {
        yellows[id] = 0;
        banDays[id] = 2;
      }
    }
  }
  final Map<String, int> playerGoals = {};
  final Map<String, int> playerApps = {};
  final Map<String, int> playerYellows = {};
  final Map<String, int> playerReds = {};
  int seasonIncome = 0;
  int seasonWages = 0;

  /// Wages paid every round: a share of the squad's market value.
  // ---- Sponsorship: money every round, tied to the league position ----
  int get sponsorIncome {
    final pos = club == null ? 20 : rankOf(club!.id);
    final p = pos <= 0 ? 20 : pos;
    final factor = (1.7 - (p - 1) * 0.03).clamp(0.9, 1.7);
    return (2500000 * factor).round();
  }

  int seasonSponsor = 0;

  int get roundWages {
    final v = (club?.players ?? const []).fold<int>(
        0, (a, p) => a + marketValue(p));
    return (v * 0.004).round();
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

  Player? playerById(String id) {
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
      marketValue(p) > 0 && marketValue(p) <= budget && (club?.players.length ?? 0) < 30;

  bool buy(Player p) {
    final c = club;
    if (c == null || !canBuy(p)) return false;
    budget -= marketValue(p);
    c.players.add(p);
    bought.add(p.id);
    sold.remove(p.id);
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

  int sellPrice(Player p) => (marketValue(p) * 0.9).round();

  bool sell(Player p) {
    final c = club;
    if (c == null || sellBlockedReason(p) != null) return false;
    c.players.removeWhere((x) => x.id == p.id);
    budget += sellPrice(p);
    sold.add(p.id);
    bought.remove(p.id);
    lineup.removeWhere((k, v) => v == p.id);
    notifyListeners();
    _persist();
    return true;
  }

  // ---- Transfer market (OSM: list, wait, buyers, offers) ----
  static const int maxAsks = 4; // players you can list at once
  static const int marketSize = 12;
  static const double minAsk = 0.75; // of the player value
  static const double maxAsk = 2.5;
  static const double agentFee = 0.10;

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

  void _refillMarket() {
    final mine = club?.id;
    final r = Random(DateTime.now().millisecondsSinceEpoch % 100000);
    var guard = 0;
    while (market.length < marketSize && guard++ < 400) {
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
        final raw = 0.0094 *
            pow(rating.toDouble(), 4.4) *
            posFactor;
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
          Listing(id, -2, (base * (0.95 + r.nextDouble() * 0.20)).round(), 3));
      if (rating >= 88) {
        Notifications.I.push(GameNotices.legend(p.ar, p.en, rating));
      }
    }
  }

  /// One day passes: listings age, some get bought by other clubs, and the
  /// players on my list may find a buyer. Price drives the odds.
  void _tickMarket() {
    final r = Random(DateTime.now().millisecondsSinceEpoch ~/ 1000 + currentRound);
    // a listed player stays on the market until somebody buys him
    market.removeWhere((l) => r.nextDouble() < 0.18);

    final gone = <String>[];
    for (final e in myAsks.entries) {
      final p = playerById(e.key);
      if (p == null) {
        gone.add(e.key);
        continue;
      }
      final value = marketValue(p).toDouble();
      final ratio = e.value / value;
      var chance = 0.55 - (ratio - 1.0) * 0.55;
      chance += ((p.rating ?? 50) - 70) / 300;
      chance = chance.clamp(0.04, 0.80);
      if (r.nextDouble() < chance) {
        final fee = (e.value * (1 - agentFee)).round();
        budget += fee;
        club?.players.removeWhere((x) => x.id == p.id);
        sold.add(p.id);
        bought.remove(p.id);
        lineup.removeWhere((k, v) => v == p.id);
        lastSaleNote = '${p.ar}|${p.en}|${e.value}';
        Notifications.I.push(GameNotices.sold(p.ar, p.en));
        gone.add(e.key);
      }
    }
    for (final id in gone) {
      myAsks.remove(id);
    }
    _refillMarket();
    _addForeignPlayers(r);
  }

  /// Sends an offer for a listed player. The selling club may accept or say no.
  String makeOffer(Listing l) {
    if (budget < l.price) return 'MONEY';
    if ((club?.players.length ?? 0) >= 30) return 'FULL';
    final p = playerById(l.playerId);
    if (p == null) {
      market.remove(l);
      notifyListeners();
      return 'GONE';
    }
    final value = marketValue(p).toDouble();
    final ratio = l.price / value;
    final r = Random(DateTime.now().millisecondsSinceEpoch);
    var chance = 0.95 - (ratio - 1.0) * 0.75;
    chance = chance.clamp(0.20, 0.95);
    if (r.nextDouble() > chance) {
      notifyListeners();
      return 'REJECT';
    }
    budget -= l.price;
    final from = clubById(l.clubId);
    from?.players.removeWhere((x) => x.id == p.id);
    club?.players.add(p);
    bought.add(p.id);
    sold.remove(p.id);
    market.remove(l);
    _refillMarket();
    notifyListeners();
    _persist();
    return 'DONE';
  }

  String? lastSaleNote;

  // Training and development
  String trainingFocus = 'MID'; // the line the coaches work with this week

  /// Six training slots. The manager puts players in each one; a session runs
  /// every two hours (twelve a day). An empty set of slots raises a notice.
  final List<List<String>> trainingSlots = List.generate(6, (_) => <String>[]);

  bool get trainingSlotsEmpty =>
      trainingSlots.every((slot) => slot.isEmpty);

  int get trainingSlotCount =>
      trainingSlots.fold(0, (n, slot) => n + slot.length);

  void addToTrainingSlot(int slot, String playerId) {
    if (slot < 0 || slot >= trainingSlots.length) return;
    if (trainingSlots.any((s) => s.contains(playerId))) return;
    trainingSlots[slot].add(playerId);
    notifyListeners();
    _persist();
  }

  void removeFromTrainingSlot(int slot, String playerId) {
    if (slot < 0 || slot >= trainingSlots.length) return;
    trainingSlots[slot].remove(playerId);
    notifyListeners();
    _persist();
  }

  void clearTrainingSlots() {
    for (final s in trainingSlots) {
      s.clear();
    }
    notifyListeners();
    _persist();
  }

  Timer? _sessions;

  /// A training session every two hours. The empty-slot notice is raised once
  /// a day, not every two hours.
  void startSessions() {
    if (_sessions != null) return;
    _sessions = Timer.periodic(const Duration(hours: 2), (_) => runSession());
    runSession();
  }

  void runSession() {
    if (schedule.isEmpty || club == null) return;
    if (!trainingSlotsEmpty) return;
    Notifications.I.push(GameNotices.emptyTraining(todayKey));
  }
  int devPoints = 3;
  final Map<String, int> boosts = {}; // playerId -> rating boost
  final Map<String, int> progress = {}; // playerId -> 0..9 toward next +1

  int ratingOf(Player p) => (p.rating ?? 50) + (boosts[p.id] ?? 0);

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

  bool spendDevPoint(Player p) {
    if (devPoints <= 0) return false;
    devPoints--;
    boosts[p.id] = (boosts[p.id] ?? 0) + 1;
    notifyListeners();
    _persist();
    return true;
  }

  void _applyTraining() {
    final c = club;
    if (c == null) return;
    // Three sessions of eight hours every day. The line the coach is working
    // with gets the full sessions, the rest keep ticking over. Better training
    // grounds multiply both.
    for (final p in c.players) {
      if (injured(p.id)) continue;
      // A player the manager put in a training slot gets the full sessions;
      // with no slots used the coach's line still drives it.
      final focused = trainingSlotsEmpty
          ? p.grp == trainingFocus
          : trainingSlots.any((s) => s.contains(p.id));
      final gain = ((focused ? 3 : 1) * trainingQuality).round();
      final cur = (progress[p.id] ?? 0) + gain;
      if (cur >= 10) {
        if ((boosts[p.id] ?? 0) < 6) boosts[p.id] = (boosts[p.id] ?? 0) + 1;
        progress[p.id] = cur - 10;
      } else {
        progress[p.id] = cur;
      }
    }
    devPoints++;
  }

  // ---------- stadium ----------
  int get baseCapacity => 18000 + ((club?.rating ?? 50) * 600).round();

  int get stadiumCapacity => baseCapacity + capacityLevel * seatsPerLevel;

  bool get stadiumUnderConstruction =>
      capacityBuildDays > 0 || pitchBuildDays > 0 || trainingBuildDays > 0;

  /// Extra home performance from the pitch level: 2% per level (max 6%).
  double get pitchHomeBoost => pitchLevel * 0.02;

  /// Training quality multiplier from the training ground level.
  double get trainingQuality => 1 + trainingLevel * 0.10;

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
      levelOf(kind) < 3 &&
      !stadiumUnderConstruction &&
      budget >= costOf(kind);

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
    final posFactor = pos <= 0 ? 0.7 : (1.0 - (pos - 1) * 0.02).clamp(0.6, 1.0);
    final seats = (stadiumCapacity * (0.72 * posFactor + 0.1)).round();
    return seats * ticketPrice;
  }

  GamePlan get gamePlan =>
      gamePlans.firstWhere((p) => p.id == plan, orElse: () => gamePlans[3]);

  int get tacklingIndex =>
      tacklingLevels.indexWhere((t) => t.id == tackling).clamp(0, 3);

  /// Referee for the next fixture, stable per fixture id.
  RefereeColour get referee {
    final f = myFixture;
    final seed = f == null ? 0 : f.id.hashCode.abs();
    return refereeColours[seed % refereeColours.length];
  }

  bool get tackleSafe =>
      tacklingIndex <= refereeColours[refereeColours.indexOf(referee)].maxTackle;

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

  double get _planBonus {
    switch (plan) {
      case 'shoot':
        return 0.6;
      case 'counter':
        return 0.9;
      case 'wings':
        return 0.7;
      case 'longball':
        return 0.4;
      default:
        return 0.8;
    }
  }

  List<Slot> get slots => formationFor(formationCode).slots;
  PlayStyle get style => styleFor(styleId);
  int get formationFit => styleFit(styleId, formationCode);

  final GameRepository gameRepo = GameRepository();
  List<Fixture> schedule = [];
  final Map<String, MatchResult> results = {};
  int currentRound = 1;
  String? lastPlayedDay;
  int lastTickDayNo = 0;
  DateTime? seasonStart; // day 1 of the season (first preparation day)

  static const int kickoffHour = 21;

  /// OSM starts every season with three preparation days without league
  /// matches. Round 1 kicks off on the fourth day.
  static const int prepDays = 3;

  /// The real Egyptian Premier League shape: one single round of 21 rounds
  /// for 21 clubs (one club rests each round), then the table splits into a
  /// championship group (1-7, seven more rounds) and a relegation group
  /// (8-21, thirteen more rounds). Points carry into the group.
  static const int phaseOneRounds = 21;
  static const int championshipSize = 7;
  static const int leagueRounds = 34; // 21 + 13, the longest path

  int get maxRoundNo => schedule.isEmpty
      ? leagueRounds
      : schedule.map((f) => f.round).reduce(max);

  /// The nine days the Egypt Cup owns: two legs for each of the four rounds
  /// before the final, then the final itself. They come after the league and
  /// carry no league round.
  static const List<int> cupLegDays = [38, 39, 40, 41, 42, 43, 44, 45];
  static const int cupFinalDay = 46;
  static const List<int> cupDays = [38, 39, 40, 41, 42, 43, 44, 45, 46];
  static const int superCupDay = 47;
  static const int seasonDays = 47;

  /// League rounds run on consecutive days after the preparation days, with no
  /// cup day in between: round 1 is day 4 and round 34 is day 37.
  int dayOfRound(int round) => prepDays + round;

  /// 1 on the first day of the season, counting real calendar days.
  int get seasonDay {
    final s = seasonStart;
    if (s == null) return 1;
    final start = DateTime(s.year, s.month, s.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(start).inDays + 1;
  }

  bool isCupDay(int day) => cupDays.contains(day);

  DateTime dayStart(int day) {
    final s = seasonStart ?? DateTime.now();
    return DateTime(s.year, s.month, s.day, kickoffHour)
        .add(Duration(days: day - 1));
  }

  DateTime kickoffFor(int round) => dayStart(dayOfRound(round));

  /// The whole season as days: what happens on each one.
  List<(int day, String ar, String en)> get calendarDays {
    final out = <(int, String, String)>[];
    const en = ['Round of 32', 'Round of 16', 'Quarter-final', 'Semi-final'];
    for (var d = 1; d <= seasonDays; d++) {
      if (d <= prepDays) {
        out.add((d, 'إعداد', 'Pre-season'));
        continue;
      }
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
        final round = leg ~/ 2;
        final second = leg.isOdd;
        out.add((
          d,
          'كأس مصر · ${_cupRoundNames[round]}${second ? ' (الإياب)' : ' (الذهاب)'}',
          'Egypt Cup · ${en[round]} (${second ? '2nd leg' : '1st leg'})'
        ));
        continue;
      }
      final r = d - prepDays;
      if (r >= 1 && r <= leagueRounds) {
        if (r <= phaseOneRounds) {
          out.add((d, 'الجولة $r', 'Round $r'));
        } else if (r <= phaseOneRounds + championshipSize) {
          out.add((d, 'الجولة $r · المرحلة التانية',
              'Round $r · Second phase'));
        } else {
          out.add((d, 'الجولة $r · مجموعة الهبوط',
              'Round $r · Relegation group'));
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
    final now = DateTime.now();
    final k = nextKickoff;
    final days = DateTime(k.year, k.month, k.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    return days < 0 ? 0 : days;
  }

  DateTime get nextKickoff => kickoffFor(currentRound);

  bool get matchDue => !DateTime.now().isBefore(nextKickoff);

  Duration get untilKickoff => nextKickoff.difference(DateTime.now());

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
  /// Applies relegation and promotion to the club list for the new season.
  void _rollSeasonOver() {
    final base = league?.clubs;
    if (base == null || base.isEmpty || schedule.isEmpty) return;
    final order = table.map((r) => r.clubId).toList();
    if (order.length < 4) return;
    final pool = divisionBelow.map((c) => c.id).toList();
    if (pool.length < 3) return;
    seasonNumber += 1;
    final roll = rolloverSeason(
      tableOrder: order,
      poolIds: pool,
      userClubId: club?.id ?? -1,
      seed: seasonNumber * 7919 + 13,
      downCount: 4,
      upCount: 4,
    );
    final byId = <int, Club>{
      for (final c in base) c.id: c,
      for (final c in divisionBelow) c.id: c,
    };
    final next = <Club>[];
    for (final id in roll.clubs) {
      final c = byId[id];
      if (c != null) next.add(c);
    }
    if (next.length == base.length) {
      _seasonClubs = next;
      lastRollover = roll;
    }
  }

  /// Screenshot helper: play the whole season out and roll it over, so the
  /// new club list can be seen without waiting fifty-six days.
  void demoRollSeason() {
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
    // The season that just ended decides who goes down and who comes up.
    _rollSeasonOver();
    results.clear();
    playerGoals.clear();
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
    seasonStart = DateTime.now();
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
    final from = d > lastTickDayNo ? lastTickDayNo + 1 : d;
    final n = (d - from + 1).clamp(1, 14);
    lastTickDayNo = d;
    for (var i = 0; i < n; i++) {
      _tickStadium();
      _tickMarket();
      _applyTraining();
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
    await syncSharedRound();
    if (syncToNow() > 0) {
      await publishRoundResults();
      notifyListeners();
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

  /// Adopts the results other managers' devices already wrote for the round
  /// that is being played. The season is one, so a fixture has one result.
  Future<void> syncSharedRound() async {
    if (!firebaseReady || schedule.isEmpty) return;
    final shared = await SeasonCloud.I.roundResults(currentRound);
    if (shared.isEmpty) return;
    var changed = false;
    for (final e in shared.entries) {
      if (results.containsKey(e.key)) continue;
      final parts = e.value.split('-');
      if (parts.length != 2) continue;
      final f = schedule.where((x) => x.id == e.key).toList();
      if (f.isEmpty) continue;
      results[e.key] = MatchResult(
        homeId: f.first.homeId,
        awayId: f.first.awayId,
        homeGoals: int.tryParse(parts[0]) ?? 0,
        awayGoals: int.tryParse(parts[1]) ?? 0,
        homePossession: 50,
        homeShots: 0,
        awayShots: 0,
        homeOnTarget: 0,
        awayOnTarget: 0,
        events: const [],
        motmAr: '',
        motmEn: '',
      );
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Writes the fixture this device played, so the other managers see the same
  /// score. A fixture another device already wrote stays as it is.
  Future<void> publishRoundResults() async {
    if (!firebaseReady) return;
    final mine = myFixture;
    if (mine == null) return;
    final r = results[mine.id];
    if (r == null) return;
    await SeasonCloud.I.writeRoundResults(
        mine.round, {mine.id: '${r.homeGoals}-${r.awayGoals}'});
  }

  void stopClock() {
    _clock?.cancel();
    _clock = null;
  }

  int syncToNow() {
    if (schedule.isEmpty) return 0;
    if (seasonStart == null) seasonStart = DateTime.now();
    _tickDays();
    _maybeSplit();
    if (!matchDue) return 0;
    if (lastPlayedDay == todayKey) return 0;
    if (!lineupComplete) {
      Notifications.I.push(
          GameNotices.missingPlayers(11 - startingXI.length));
      return 0;
    }
    final due = myFixture;
    if (due != null) {
      final other = clubById(due.homeId == club?.id ? due.awayId : due.homeId);
      if (other != null) {
        Notifications.I.push(GameNotices.kickoff(other.ar, other.en));
      }
    }
    _simulateRound();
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
      final raw = await rootBundle.loadString('assets/data/second_division.json');
      final d = LeagueData.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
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

  /// The Egyptian Premier League split: after the single round (21 rounds for
  /// 21 clubs, one bye each) the table breaks into a championship group (1-7)
  /// and a relegation group (8-21). Each group then plays a single round inside
  /// itself — seven rounds for the top seven, thirteen for the other fourteen —
  /// and the points from the first phase carry into the group table.
  void _buildSplit() {
    if (splitDone) return;
    final t = phaseOneTable;
    if (t.length < phaseOneRounds) return;
    champGroup = t.take(championshipSize).map((r) => r.clubId).toList();
    relGroup = t.skip(championshipSize).map((r) => r.clubId).toList();
    for (final f in generateSchedule(champGroup, seed: 707070)) {
      schedule.add(Fixture(f.round + phaseOneRounds, f.homeId, f.awayId));
    }
    for (final f in generateSchedule(relGroup, seed: 808080)) {
      schedule.add(Fixture(f.round + phaseOneRounds, f.homeId, f.awayId));
    }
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
    bool plays(int round) => schedule.any((f) =>
        f.round == round && (f.homeId == c.id || f.awayId == c.id));
    if (plays(1)) return;
    final maxRound = schedule.map((f) => f.round).reduce((a, b) => a > b ? a : b);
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
    final today = DateTime.now();
    final key =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    return lastPlayedDay == key;
  }

  String get todayKey {
    final t = DateTime.now();
    return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  }

  MatchResult? resultFor(Fixture f) => results[f.id];

  TeamSetup setupFor(Club c, {required bool human}) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    var avg = 0.0;
    if (xi.isNotEmpty) {
      avg = xi.map(effectiveRating).reduce((a, b) => a + b) / xi.length;
    }
    return TeamSetup(
      clubId: c.id,
      nameAr: c.ar,
      nameEn: c.en,
      squadRating: c.rating ?? 50,
      xiRating: (avg == 0 ? (c.rating ?? 50) : avg) *
          (human && campActive ? 1 + Scouting.campBonus : 1),
      tactic: human ? tactic : _aiTactic(c),
      press: human ? press : _aiPress(c),
      styleBonus: human ? _humanBonus : _aiStyleBonus(c),
      tackling: human ? tacklingIndex : 1,
      human: human,
      positionPenalty: human ? lineupPenalty : 0,
    );
  }

  double get _humanBonus {
    var b = _planBonus;
    b += (styleSlider - 50) / 40.0;
    b += (tempoSlider - 50) / 90.0;
    b += offsideTrap ? 0.35 : 0;
    b += marking == 'man' ? 0.25 : 0.0;
    b += tacklingIndex == 3 ? -0.5 : (tacklingIndex == 2 ? 0.2 : 0.0);
    b += _specialistBonus;
    final g = gamePlan.goodFormations;
    if (g.contains(formationCode)) b += 0.6;
    return b;
  }

  double _aiStyleBonus(Club c) {
    final f = formations.map((x) => styleFit(_aiStyleFor(c), x.code)).reduce((a, b) => a + b);
    return (f / formations.length) * 1.2;
  }

  String _aiStyleFor(Club c) {
    final r = c.rating ?? 50;
    if (r >= 62) return 'highpress';
    if (r <= 52) return 'lowblock';
    return 'balanced';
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
    final f = xi.map((p) => fitnessPct(p.id)).reduce((a, b) => a + b) / xi.length;
    return ((100 - f) / 100).clamp(0.0, 1.0);
  }

  /// 0..1, used by the shootout so a low-morale squad misses more.
  double moraleOf11(Club c, {required bool human}) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    if (xi.isEmpty) return 0.7;
    final m = xi.map((p) => moralePct(p.id)).reduce((a, b) => a + b) / xi.length;
    return (m / 100).clamp(0.0, 1.0);
  }

  List<PlayerPick> picksFor(Club c, {required bool human}) {
    final xi = human ? startingXI : c.byRating.take(11).toList();
    return xi
        .map((p) => PlayerPick(p.id, p.ar, p.en, p.grp, effectiveRating(p).round()))
        .toList();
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
      for (final f in roundFixtures) {
        if (results.containsKey(f.id)) continue;
        final hc = clubById(f.homeId);
        final ac = clubById(f.awayId);
        if (hc == null || ac == null) continue;
        results[f.id] = simulateMatch(
          refereeStrictness: refereeColours.indexOf(referee),
          home: setupFor(hc, human: false),
          away: setupFor(ac, human: false),
          round: f.round,
          homeSquad: picksFor(hc, human: false),
          awaySquad: picksFor(ac, human: false),
        );
      }
      lastPlayedDay = todayKey;
      lastMatchIncome = 0;
      return null;
    }

    for (final f in roundFixtures) {
      if (results.containsKey(f.id)) continue;
      final hc = clubById(f.homeId);
      final ac = clubById(f.awayId);
      if (hc == null || ac == null) continue;
      final isMine = f.id == mine.id;
      final res = simulateMatch(
        refereeStrictness: refereeColours.indexOf(referee),
        home: setupFor(hc, human: isMine && f.homeId == c.id),
        away: setupFor(ac, human: isMine && f.awayId == c.id),
        round: f.round,
        homePitchBoost: f.homeId == c.id ? pitchHomeBoost : 0,
        homeSquad: picksFor(hc, human: isMine && f.homeId == c.id),
        awaySquad: picksFor(ac, human: isMine && f.awayId == c.id),
        homeBench: benchFor(hc, human: isMine && f.homeId == c.id),
        awayBench: benchFor(ac, human: isMine && f.awayId == c.id),
      );
      results[f.id] = res;
    }
    final myRes = results[mine.id];
    if (myRes != null) {
      for (final ev in myRes.events) {
        final pid = ev.playerId;
        if (pid == null) continue;
        if (ev.type == 'goal') {
          playerGoals[pid] = (playerGoals[pid] ?? 0) + 1;
        } else if (ev.type == 'card') {
          playerYellows[pid] = (playerYellows[pid] ?? 0) + 1;
        } else if (ev.type == 'red') {
          playerReds[pid] = (playerReds[pid] ?? 0) + 1;
        }
      }
      for (final id in lineup.values) {
        playerApps[id] = (playerApps[id] ?? 0) + 1;
      }
      _applyDiscipline(myRes);
      final won = (myRes.homeId == c.id ? myRes.homeGoals : myRes.awayGoals) >
          (myRes.homeId == c.id ? myRes.awayGoals : myRes.homeGoals);
      final drew = myRes.homeGoals == myRes.awayGoals;
      _tickPlayers(won: won, drew: drew, lost: !won && !drew);
    }
    lastPlayedDay = todayKey;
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
    final sponsor = sponsorIncome;
    budget += sponsor;
    seasonSponsor += sponsor;
    return results[mine.id];
  }

  void advanceRound() {
    final maxRound = schedule.isEmpty ? 1 : schedule.map((f) => f.round).reduce(max);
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
      return buildTable(
          clubs.map((c) => c.id).toList(), results.values.toList());
    }
    return [...groupTable(champGroup), ...groupTable(relGroup)];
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
      final mine = schedule
          .where((f) => f.homeId == me || f.awayId == me)
          .toList()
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

  Future<void> _persist() async {
    if (!firebaseReady) return;
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return;
    }
    if (uid == null) return;
    saving = true;
    final state = GameState(
      clubId: club?.id,
      round: currentRound,
      results: results.map((k, v) => MapEntry(k, '${v.homeGoals}-${v.awayGoals}')),
      lineup: Map<String, String>.from(lineup),
      tactic: tactic,
      press: press,
      formation: formationCode,
      style: styleId,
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
      trainingSlots: {
        for (var i = 0; i < trainingSlots.length; i++)
          '$i': trainingSlots[i].join(','),
      },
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
      specialists: Map<String, String>.from(specialists),
      cup: cupTies
          .map((t) => '${t.round}|${t.homeId}|${t.awayId}|${t.encode()}')
          .toList(),
      cupRound: cupRound,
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
      claimedMissions: claimedMissions.toList(),
      seasonClubIds:
          (_seasonClubs ?? const <Club>[]).map((c) => c.id).toList(),
      seasonNumber: seasonNumber,
    );
    final err = await gameRepo.save(uid, state);
    if (err != null) {
      saveError = err;
      notifyListeners();
    } else if (saveError != null) {
      saveError = null;
      notifyListeners();
    }
    final mine = myFixture;
    if (mine != null) {
      final r = results[mine.id];
      if (r != null) {
        final ok = await gameRepo.claimMatch(
          uid: uid,
          seasonId: '2026-2027',
          matchId: mine.id,
          homeId: mine.homeId,
          awayId: mine.awayId,
          homeGoals: r.homeGoals,
          awayGoals: r.awayGoals,
          round: mine.round,
        );
        if (!ok) {
          saveError = 'MATCH_WRITE';
          notifyListeners();
        }
      }
    }
    saving = false;
  }

  Future<void> restore(GameState g) async {
    currentRound = g.round;
    lastPlayedDay = g.lastPlayedDay;
    tactic = g.tactic;
    press = g.press;
    formationCode = g.formation;
    styleId = g.style;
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
    for (var i = 0; i < trainingSlots.length; i++) {
      trainingSlots[i]
        ..clear()
        ..addAll((g.trainingSlots['$i'] ?? '')
            .split(',')
            .where((id) => id.isNotEmpty));
    }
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
    specialists
      ..clear()
      ..addAll(g.specialists);
    cupRound = g.cupRound;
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
      final t = CupTie(int.tryParse(parts[0]) ?? 0,
          int.tryParse(parts[1]) ?? 0, int.tryParse(parts[2]) ?? 0);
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
    if (cupTies.isEmpty) _buildCup();
    bought
      ..clear()
      ..addAll(g.bought);
    sold
      ..clear()
      ..addAll(g.sold);
    _applyTransfers();
    seasonStart = g.seasonStart == null ? null : DateTime.tryParse(g.seasonStart!);
    lineup.clear();
    lineup.addAll(g.lineup);
    pruneLineup();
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
        _buildCup();
        currentRound = 1;
        results.clear();
        // The game always opens on round one, day one: three preparation
        // days, then round 1 on day four. A screenshot that needs a season in
        // progress asks for it explicitly with ?played=<rounds>.
        seasonStart = DateTime.now();
        lastTickDayNo = 0;
        final played =
            int.tryParse(Uri.base.queryParameters['played'] ?? '') ?? 0;
        for (var i = 0; i < played; i++) {
          // a played round is a day: training, building and the market tick too
          lastTickDayNo = 0;
          seasonStart = DateTime.now().subtract(Duration(days: i + 1));
          _tickDays();
          _maybeSplit();
          _simulateRound();
          currentRound++;
        }
        if (played > 0) _syncCup();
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
      league = await repo.load();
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
        email: email.trim(), password: password);
  }

  Future<void> signUp(String email, String password) async {
    final cred = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email.trim(), password: password);
    final prefix = email.trim().split('@').first;
    await cred.user?.updateDisplayName(prefix);
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    user = null;
    club = null;
    league = null;
    lineup.clear();
    notifyListeners();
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

  /// Takes the club for this manager. False when another manager already has
  /// it: the club is exclusive, claimed in a Firestore transaction.
  Future<bool> pickClub(Club c) async {
    if (firebaseReady) {
      final start = await SeasonCloud.I.ensureSeasonStart();
      final uid = _uid();
      if (uid != null) {
        final ok = await SeasonCloud.I.claimClub(
            uid: uid, displayName: user?.name ?? '', clubId: c.id);
        if (!ok) return false;
      }
      // One season for everybody: a manager who joins late joins the calendar
      // where it is today and plays the rounds that are left.
      seasonStart = start ?? DateTime.now();
      currentRound =
          SeasonCloud.I.roundFor(seasonStart!, maxRound: leagueRounds);
    } else {
      seasonStart = DateTime.now();
      currentRound = 1;
    }
    club = c;
    _publishProfile(c);
    lastTickDayNo = 0;
    results.clear();
    budget = 45000000 + ((c.rating ?? 50) * 900000).round();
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

  /// The round the manager paid for protection in.
  int? protectionRound;

  bool get protectionActive => protectionRound == currentRound;

  void applyProtection(int round) {
    protectionRound = round;
    notifyListeners();
    _persist();
  }

  /// The camp the manager paid for this round.
  int? campRound;

  void applyCamp(int round) {
    campRound = round;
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
    await gameRepo.publishProfile(uid,
        displayName: user?.name ?? '', clubId: c.id);
  }

  ManagersWatcher? _managers;

  /// Starts listening for managers who sign up and pick a club after this
  /// device last looked. One notice per new manager.
  void watchNewManagers() {
    if (!firebaseReady) return;
    _managers ??= ManagersWatcher(onNew: (name, clubId) {
      final c = clubById(clubId);
      Notifications.I.push(
          GameNotices.newManager(name, c?.ar ?? '', c?.en ?? ''));
    });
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
        .map((p) => PlayerPick(p.id, p.ar, p.en, p.grp, effectiveRating(p).round()))
        .toList();
  }

  /// From kick off until the manager has watched the match, the tactics and
  /// the eleven are closed: the match is already being played.
  bool matchWatched = false;
  bool get lineupLocked => !matchWatched && lastPlayedDay == todayKey;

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

  static const Map<String, int> _lineOf = {'GK': 0, 'DEF': 1, 'MID': 2, 'FWD': 3};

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
      out.add('${p.ar} (${p.posAr}) في مركز ${slot.labelAr} — خصم \u2066${pen.toStringAsFixed(1)}\u2069');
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
      final pool = c.ofGroup(slot.group).where((p) => !used.contains(p.id)).toList();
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
      final pool = c.ofGroup(slot.group).where((p) => !used.contains(p.id)).toList();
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
      final exact = c.players
          .where((p) =>
              !used.contains(p.id) &&
              p.grp == slot.group &&
              prefs.isNotEmpty &&
              prefs.first == p.pos)
          .toList()
        ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
      final pool = exact.isNotEmpty
          ? exact
          : (c.players.where((p) => !used.contains(p.id) && p.grp == slot.group).toList()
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

  void setStyle(String id) {
    styleId = id;
    final st = styleFor(id);
    tactic = st.tactic;
    press = st.press;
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
      final pool = c.ofGroup(slot.group)
          .where((p) => available(p.id) && !used.contains(p.id))
          .toList();
      if (pool.isEmpty) continue;
      pool.sort((a, b) => effectiveRating(b).compareTo(effectiveRating(a)));
      lineup[slot.key] = pool.first.id;
      used.add(pool.first.id);
    }
  }

  List<Player> get startingXI {
    final out = <Player>[];
    for (final s in slots) {
      final p = playerIn(s.key);
      if (p != null) out.add(p);
    }
    return out;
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
    lineup[slotKey] = playerId;
    notifyListeners();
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
