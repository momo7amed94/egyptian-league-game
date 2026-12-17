import 'package:cloud_firestore/cloud_firestore.dart';

/// Persistence for everything that is not reference data.
///
/// Server is the source of truth. The client keeps an in-memory mirror so the
/// screens stay usable when a write is rejected or the network drops.
class GameState {
  final int? clubId;
  final int round;
  final Map<String, String> results; // fixtureId -> "2-1"
  final Map<String, String> lineup;
  final String tactic;
  final String press;
  final String formation;
  final String style;
  final String plan;
  final int pressSlider;
  final int styleSlider;
  final int tempoSlider;
  final String lineAttack;
  final String lineMid;
  final String lineDef;
  final String marking;
  final bool offsideTrap;
  final String tackling;
  final String trainingFocus;
  /// Six training slots: slot index -> comma separated player ids.
  final Map<String, String> trainingSlots;
  final int devPoints;
  final Map<String, int> boosts;
  final Map<String, String> specialists;
  final List<String> cup;
  final int cupRound;
  final int? cupChampion;
  final int? superHome;
  final int? superAway;
  final int? superHomeGoals;
  final int? superAwayGoals;
  final int? superWinner;
  final int budget;
  final int capacityLevel;
  final int pitchLevel;
  final int trainingLevel;
  final int capacityBuildDays;
  final int pitchBuildDays;
  final int trainingBuildDays;
  final int seasonIncome;
  final int seasonWages;
  final int seasonSponsor;
  final List<String> market;
  final Map<String, int> asks;
  final List<String> bought;
  final List<String> sold;
  final String? seasonStart;
  final String? lastPlayedDay;
  final List<String> claimedMissions;
  final List<int> seasonClubIds;
  final int seasonNumber;

  const GameState({
    this.clubId,
    this.round = 1,
    this.results = const {},
    this.lineup = const {},
    this.tactic = 'balanced',
    this.press = 'mid',
    this.formation = '4-2-3-1',
    this.style = 'balanced',
    this.plan = 'passing',
    this.pressSlider = 50,
    this.styleSlider = 50,
    this.tempoSlider = 50,
    this.lineAttack = 'attack_only',
    this.lineMid = 'stay',
    this.lineDef = 'defend_deep',
    this.marking = 'zone',
    this.offsideTrap = false,
    this.tackling = 'normal',
    this.trainingFocus = 'fitness',
    this.trainingSlots = const {},
    this.devPoints = 3,
    this.boosts = const {},
    this.specialists = const {},
    this.cup = const [],
    this.cupRound = 0,
    this.cupChampion,
    this.superHome,
    this.superAway,
    this.superHomeGoals,
    this.superAwayGoals,
    this.superWinner,
    this.budget = 45000000,
    this.capacityLevel = 0,
    this.pitchLevel = 0,
    this.trainingLevel = 0,
    this.capacityBuildDays = 0,
    this.pitchBuildDays = 0,
    this.trainingBuildDays = 0,
    this.seasonIncome = 0,
    this.seasonWages = 0,
    this.seasonSponsor = 0,
    this.market = const [],
    this.asks = const {},
    this.bought = const [],
    this.sold = const [],
    this.seasonStart,
    this.lastPlayedDay,
    this.claimedMissions = const [],
    this.seasonClubIds = const [],
    this.seasonNumber = 1,
  });

  GameState copyWith({
    int? clubId,
    int? round,
    Map<String, String>? results,
    Map<String, String>? lineup,
    String? tactic,
    String? press,
    String? formation,
    String? style,
    String? plan,
    int? pressSlider,
    int? styleSlider,
    int? tempoSlider,
    String? lineAttack,
    String? lineMid,
    String? lineDef,
    String? marking,
    bool? offsideTrap,
    String? tackling,
    String? trainingFocus,
    Map<String, String>? trainingSlots,
    int? devPoints,
    Map<String, int>? boosts,
    Map<String, String>? specialists,
    List<String>? cup,
    int? cupRound,
    int? cupChampion,
    int? superHome,
    int? superAway,
    int? superHomeGoals,
    int? superAwayGoals,
    int? superWinner,
    int? budget,
    List<String>? bought,
    List<String>? sold,
    String? seasonStart,
    String? lastPlayedDay,
    List<String>? claimedMissions,
    List<int>? seasonClubIds,
    int? seasonNumber,
  }) =>
      GameState(
        clubId: clubId ?? this.clubId,
        round: round ?? this.round,
        results: results ?? this.results,
        lineup: lineup ?? this.lineup,
        tactic: tactic ?? this.tactic,
        press: press ?? this.press,
        formation: formation ?? this.formation,
        style: style ?? this.style,
        plan: plan ?? this.plan,
        pressSlider: pressSlider ?? this.pressSlider,
        styleSlider: styleSlider ?? this.styleSlider,
        tempoSlider: tempoSlider ?? this.tempoSlider,
        lineAttack: lineAttack ?? this.lineAttack,
        lineMid: lineMid ?? this.lineMid,
        lineDef: lineDef ?? this.lineDef,
        marking: marking ?? this.marking,
        offsideTrap: offsideTrap ?? this.offsideTrap,
        tackling: tackling ?? this.tackling,
        trainingFocus: trainingFocus ?? this.trainingFocus,
        trainingSlots: trainingSlots ?? this.trainingSlots,
        devPoints: devPoints ?? this.devPoints,
        boosts: boosts ?? this.boosts,
        specialists: specialists ?? this.specialists,
        cup: cup ?? this.cup,
        cupRound: cupRound ?? this.cupRound,
        cupChampion: cupChampion ?? this.cupChampion,
        superHome: superHome ?? this.superHome,
        superAway: superAway ?? this.superAway,
        superHomeGoals: superHomeGoals ?? this.superHomeGoals,
        superAwayGoals: superAwayGoals ?? this.superAwayGoals,
        superWinner: superWinner ?? this.superWinner,
        budget: budget ?? this.budget,
        bought: bought ?? this.bought,
        sold: sold ?? this.sold,
        seasonStart: seasonStart ?? this.seasonStart,
        lastPlayedDay: lastPlayedDay ?? this.lastPlayedDay,
        claimedMissions: claimedMissions ?? this.claimedMissions,
        seasonClubIds: seasonClubIds ?? this.seasonClubIds,
        seasonNumber: seasonNumber ?? this.seasonNumber,
      );
}

class GameRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  Future<GameState?> load(String uid) async {
    try {
      final snap = await _user(uid).get();
      if (!snap.exists) return null;
      final d = snap.data() ?? const {};
      return GameState(
        clubId: (d['club_id'] as num?)?.toInt(),
        round: (d['round'] as num?)?.toInt() ?? 1,
        results: Map<String, String>.from(
            (d['results'] as Map?)?.cast<String, String>() ?? const {}),
        lineup: Map<String, String>.from(
            (d['lineup'] as Map?)?.cast<String, String>() ?? const {}),
        tactic: (d['tactic'] as String?) ?? 'balanced',
        press: (d['press'] as String?) ?? 'mid',
        formation: (d['formation'] as String?) ?? '4-2-3-1',
        style: (d['style'] as String?) ?? 'balanced',
        plan: (d['plan'] as String?) ?? 'passing',
        pressSlider: (d['press_slider'] as num?)?.toInt() ?? 50,
        styleSlider: (d['style_slider'] as num?)?.toInt() ?? 50,
        tempoSlider: (d['tempo_slider'] as num?)?.toInt() ?? 50,
        lineAttack: (d['line_attack'] as String?) ?? 'attack_only',
        lineMid: (d['line_mid'] as String?) ?? 'stay',
        lineDef: (d['line_def'] as String?) ?? 'defend_deep',
        marking: (d['marking'] as String?) ?? 'zone',
        offsideTrap: (d['offside_trap'] as bool?) ?? false,
        tackling: (d['tackling'] as String?) ?? 'normal',
        trainingFocus: (d['training_focus'] as String?) ?? 'fitness',
        trainingSlots: (d['training_slots'] as Map?)?.map(
                (k, v) => MapEntry('$k', '$v')) ??
            const {},
        specialists: Map<String, String>.from(
            (d['specialists'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ??
                const {}),
        cup: (d['cup'] as List?)?.map((e) => '$e').toList() ?? const [],
        cupRound: (d['cup_round'] as num?)?.toInt() ?? 0,
        cupChampion: (d['cup_champion'] as num?)?.toInt(),
        superHome: (d['super_home'] as num?)?.toInt(),
        superAway: (d['super_away'] as num?)?.toInt(),
        superHomeGoals: (d['super_hg'] as num?)?.toInt(),
        superAwayGoals: (d['super_ag'] as num?)?.toInt(),
        superWinner: (d['super_winner'] as num?)?.toInt(),
        budget: (d['budget'] as num?)?.toInt() ?? 45000000,
        capacityLevel: (d['capacity_level'] as num?)?.toInt() ?? 0,
        pitchLevel: (d['pitch_level'] as num?)?.toInt() ?? 0,
        trainingLevel: (d['training_level'] as num?)?.toInt() ?? 0,
        capacityBuildDays: (d['capacity_build'] as num?)?.toInt() ?? 0,
        pitchBuildDays: (d['pitch_build'] as num?)?.toInt() ?? 0,
        trainingBuildDays: (d['training_build'] as num?)?.toInt() ?? 0,
        seasonIncome: (d['season_income'] as num?)?.toInt() ?? 0,
        seasonWages: (d['season_wages'] as num?)?.toInt() ?? 0,
        seasonSponsor: (d['season_sponsor'] as num?)?.toInt() ?? 0,
        market: (d['market'] as List?)?.map((e) => '$e').toList() ?? const [],
        asks: Map<String, int>.from(
            (d['asks'] as Map?)?.map((k, v) => MapEntry('$k', (v as num).toInt())) ??
                const {}),
        bought: (d['bought'] as List?)?.map((e) => '$e').toList() ?? const [],
        sold: (d['sold'] as List?)?.map((e) => '$e').toList() ?? const [],
        devPoints: (d['dev_points'] as num?)?.toInt() ?? 3,
        boosts: Map<String, int>.from(
            (d['boosts'] as Map?)?.map((k, v) => MapEntry('$k', (v as num).toInt())) ??
                const {}),
        seasonStart: d['season_start'] as String?,
        lastPlayedDay: d['last_played_day'] as String?,
        claimedMissions:
            (d['missions_claimed'] as List?)?.map((e) => '$e').toList() ??
                const [],
        seasonClubIds: (d['season_club_ids'] as List?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            const [],
        seasonNumber: (d['season_number'] as num?)?.toInt() ?? 1,
      );
    } catch (_) {
      return null;
    }
  }

  /// Publishes what the other managers are allowed to see: the display name
  /// this manager chose and the club, nothing else. `joined_at` is written
  /// once, the first time a club is picked.
  Future<void> publishProfile(
    String uid, {
    required String displayName,
    required int clubId,
  }) async {
    try {
      final doc = await _user(uid).get();
      final first = !(doc.data()?.containsKey('joined_at') ?? false);
      await _user(uid).set({
        'display_name': displayName,
        'club_id': clubId,
        if (first) 'joined_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Offline: the profile is published next time a club is picked.
    }
  }

  Future<String?> save(String uid, GameState s) async {
    try {
      await _user(uid).set({
        'club_id': s.clubId,
        'round': s.round,
        'results': s.results,
        'lineup': s.lineup,
        'tactic': s.tactic,
        'press': s.press,
        'formation': s.formation,
        'style': s.style,
        'plan': s.plan,
        'press_slider': s.pressSlider,
        'style_slider': s.styleSlider,
        'tempo_slider': s.tempoSlider,
        'line_attack': s.lineAttack,
        'line_mid': s.lineMid,
        'line_def': s.lineDef,
        'marking': s.marking,
        'offside_trap': s.offsideTrap,
        'tackling': s.tackling,
        'training_focus': s.trainingFocus,
        'training_slots': s.trainingSlots,
        'specialists': s.specialists,
        'cup': s.cup,
        'cup_round': s.cupRound,
        'cup_champion': s.cupChampion,
        'super_home': s.superHome,
        'super_away': s.superAway,
        'super_hg': s.superHomeGoals,
        'super_ag': s.superAwayGoals,
        'super_winner': s.superWinner,
        'budget': s.budget,
        'capacity_level': s.capacityLevel,
        'pitch_level': s.pitchLevel,
        'training_level': s.trainingLevel,
        'capacity_build': s.capacityBuildDays,
        'pitch_build': s.pitchBuildDays,
        'training_build': s.trainingBuildDays,
        'season_income': s.seasonIncome,
        'season_wages': s.seasonWages,
        'season_sponsor': s.seasonSponsor,
        'market': s.market,
        'asks': s.asks,
        'bought': s.bought,
        'sold': s.sold,
        'dev_points': s.devPoints,
        'boosts': s.boosts,
        'season_start': s.seasonStart,
        'last_played_day': s.lastPlayedDay,
        'missions_claimed': s.claimedMissions,
        'season_club_ids': s.seasonClubIds,
        'season_number': s.seasonNumber,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Writes the result once under the owner's own season tree. A transaction
  /// re-reads the match document and refuses to overwrite an existing score.
  Future<bool> claimMatch({
    required String uid,
    required String seasonId,
    required String matchId,
    required int homeId,
    required int awayId,
    required int homeGoals,
    required int awayGoals,
    required int round,
  }) async {
    try {
      final ref = _db
          .collection('users')
          .doc(uid)
          .collection('seasons')
          .doc(seasonId)
          .collection('matches')
          .doc(matchId);
      return await _db.runTransaction<bool>((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists) return false;
        tx.set(ref, {
          'match_id': matchId,
          'round': round,
          'home_id': homeId,
          'away_id': awayId,
          'home_goals': homeGoals,
          'away_goals': awayGoals,
          'written_at': FieldValue.serverTimestamp(),
        });
        return true;
      });
    } catch (_) {
      return false;
    }
  }
}
