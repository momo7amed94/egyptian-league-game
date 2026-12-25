import '../core/clock.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:egypt_engine/economy.dart';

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
  final List<String> sessions;
  final Map<String, int> trainPoints;

  /// Bumped when a saved game needs adjusting on load. 2 = the season no
  /// longer has preparation days, so an older save's start date moves up.
  final int schemaVersion;
  final int devPoints;
  final Map<String, int> boosts;
  final Map<String, String> specialists;
  final List<String> cup;
  final int cupRound;

  /// Cup days whose server award receipt this club has already banked.
  final List<int> cupSettled;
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

  /// Every offer on the table, encoded one per entry. Nothing is reserved
  /// here: the reservation is worked out from the open ones.
  final List<String> offers;

  /// Where the club stood after the last round, so a move in the table is
  /// logged once and not on every tick.
  final int lastPosition;

  /// The names this manager gave himself and his club. The club's real name
  /// is never touched.
  final String? managerName;
  final String? clubNicknameAr;
  final String? clubNicknameEn;

  /// The deals this club did, newest first, for the league paper.
  final List<String> recentDeals;

  /// True once the manager left his club. The season is not reset.
  final bool resigned;
  final List<String> bought;
  final List<String> sold;
  final String? seasonStart;
  final String? lastPlayedDay;
  /// الوديات: اليوم اللي بيتحسب عليه السقف، وعدد اللي اتلعب فيه، وسجل النتايج.
  final String? friendliesDay;
  final int friendliesToday;
  final List<String> friendlyLog;
  final int lastTickDayNo;
  final int lastOfficialRound;
  final bool matchWatched;
  final int? scoutEnds;

  /// The round the scout went out in: one run per round.
  final int? scoutRound;

  /// What the manager calls his ground.
  final String? stadiumName;
  final List<String> scoutIds;

  /// Per player: the sum of his match ratings this season and how many
  /// matches he was rated in, so the average survives a relaunch.
  final Map<String, double> ratingSum;
  final Map<String, int> ratingGames;
  final List<String> legendSeen;
  final int legendDropRound;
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
    this.sessions = const [],
    this.trainPoints = const {},
    this.schemaVersion = 2,
    this.devPoints = 3,
    this.boosts = const {},
    this.specialists = const {},
    this.cup = const [],
    this.cupRound = 0,
    this.cupSettled = const [],
    this.cupChampion,
    this.superHome,
    this.superAway,
    this.superHomeGoals,
    this.superAwayGoals,
    this.superWinner,
    this.budget = Economy.startingBudget,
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
    this.offers = const [],
    this.lastPosition = 0,
    this.managerName,
    this.clubNicknameAr,
    this.clubNicknameEn,
    this.recentDeals = const [],
    this.resigned = false,
    this.bought = const [],
    this.sold = const [],
    this.seasonStart,
    this.lastPlayedDay,
    this.friendliesDay,
    this.friendliesToday = 0,
    this.friendlyLog = const [],
    this.lastTickDayNo = 0,
    this.lastOfficialRound = 0,
    this.matchWatched = false,
    this.scoutEnds,
    this.scoutRound,
    this.stadiumName,
    this.scoutIds = const [],
    this.claimedMissions = const [],
    this.seasonClubIds = const [],
    this.seasonNumber = 1,
    this.ratingSum = const {},
    this.ratingGames = const {},
    this.legendSeen = const [],
    this.legendDropRound = 0,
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
    List<String>? sessions,
    Map<String, int>? trainPoints,
    int? schemaVersion,
    int? devPoints,
    Map<String, int>? boosts,
    Map<String, String>? specialists,
    List<String>? cup,
    int? cupRound,
    List<int>? cupSettled,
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
    String? friendliesDay,
    int? friendliesToday,
    List<String>? friendlyLog,
    int? lastTickDayNo,
    int? lastOfficialRound,
    bool? matchWatched,
    int? scoutEnds,
    int? scoutRound,
    String? stadiumName,
    List<String>? scoutIds,
    List<String>? claimedMissions,
    List<int>? seasonClubIds,
    int? seasonNumber,
  }) => GameState(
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
    sessions: sessions ?? this.sessions,
    trainPoints: trainPoints ?? this.trainPoints,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    devPoints: devPoints ?? this.devPoints,
    boosts: boosts ?? this.boosts,
    specialists: specialists ?? this.specialists,
    cup: cup ?? this.cup,
    cupRound: cupRound ?? this.cupRound,
    cupSettled: cupSettled ?? this.cupSettled,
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
    friendliesDay: friendliesDay ?? this.friendliesDay,
    friendliesToday: friendliesToday ?? this.friendliesToday,
    friendlyLog: friendlyLog ?? this.friendlyLog,
    lastTickDayNo: lastTickDayNo ?? this.lastTickDayNo,
    lastOfficialRound: lastOfficialRound ?? this.lastOfficialRound,
    matchWatched: matchWatched ?? this.matchWatched,
    scoutEnds: scoutEnds ?? this.scoutEnds,
    scoutIds: scoutIds ?? this.scoutIds,
    claimedMissions: claimedMissions ?? this.claimedMissions,
    seasonClubIds: seasonClubIds ?? this.seasonClubIds,
    seasonNumber: seasonNumber ?? this.seasonNumber,
  );
}

class GameRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Only dedicated game-round data is shared with the resolver, not a user's
  /// private save. The staging config registers the authorized clubs and closes
  /// their input window using Firestore's clock.
  /// The exact document a listing writes. Kept as one function so the fields
  /// the server's rules check are the fields the app sends.
  static Map<String, Object> listingPayload({
    required int clubId,
    required int askPrice,
    required int round,
  }) => {
    'seller_club_id': clubId,
    'ask_price': askPrice,
    'listed_round': round,
    'sold': false,
  };

  /// The exact document a purchase request writes.
  static Map<String, Object> intentPayload({
    required String playerId,
    required int clubId,
    required String uid,
    required int price,
  }) => {
    'player_id': playerId,
    'buyer_club_id': clubId,
    'buyer_uid': uid,
    'price': price,
    'status': 'open',
  };

  /// The exact document the app keeps for its own club, so the server has a
  /// balance to settle a purchase against.
  static Map<String, Object> clubPayload({
    required int budget,
    required List<String> playerIds,
    Map<String, Object> facts = const {},
  }) => {'budget': budget, 'player_ids': playerIds, ...facts};

  /// Links this account to the club it manages, so the server can check who
  /// owns a listing or a purchase request.
  Future<void> registerManager(String seasonId, String uid, int clubId) async {
    try {
      await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('managers')
          .doc(uid)
          .set({'club_id': clubId});
    } catch (_) {
      // The server stays the source of truth; a failed link blocks the deal,
      // it never invents one.
    }
  }

  /// Hands the next round to the server before kick-off.
  ///
  /// One manager's phone stages it; the server plays it once for the whole
  /// league, so every phone shows the same result. A round already staged is
  /// left alone.
  Future<bool> stageRound({
    required String seasonId,
    required int round,
    required DateTime kickoffAt,
    required List<String> fixtureIds,
    required String inputJson,
    required Map<String, String> managerUidByClub,
  }) async {
    try {
      await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('resolver')
          .doc('current')
          .set({
            'round': round,
            'round_id': '$round',
            'kickoff_at': Timestamp.fromDate(kickoffAt),
            'fixture_ids': fixtureIds,
            'input_json': inputJson,
            'manager_uid_by_club': managerUidByClub,
            'staged_at': FieldValue.serverTimestamp(),
          });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The foreign faces the server has put on the market. The phone shows
  /// these; it never invents its own.
  Future<List<Map<String, dynamic>>> readMarket(String seasonId) async {
    try {
      final snap = await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('market')
          .get();
      return [for (final d in snap.docs) {'id': d.id, ...d.data()}];
    } catch (_) {
      return const [];
    }
  }

  /// Who manages which club this season, so the server knows whose saved
  /// eleven to use. Readable by any signed-in manager; it holds no secrets.
  Future<Map<String, String>> readManagers(String seasonId) async {
    final out = <String, String>{};
    try {
      final snap = await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('managers')
          .get();
      for (final d in snap.docs) {
        final clubId = (d.data()['club_id'] as num?)?.toInt();
        if (clubId != null) out['$clubId'] = d.id;
      }
    } catch (_) {
      // No list means the stage carries no manager map; the round still plays.
    }
    return out;
  }

  /// Mirrors this club's balance and squad to the server, so a purchase has a
  /// real balance to settle against.
  Future<void> writeClub({
    required String seasonId,
    required String uid,
    required int clubId,
    required int budget,
    required List<String> playerIds,
    Map<String, Object> facts = const {},
  }) async {
    try {
      await registerManager(seasonId, uid, clubId);
      await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('clubs')
          .doc('$clubId')
          .set(
            clubPayload(budget: budget, playerIds: playerIds, facts: facts),
            SetOptions(merge: true),
          );
    } catch (_) {
      // Nothing to invent: the server keeps the last balance it was given.
    }
  }

  /// Puts a player on the server's transfer list. The club is the seller; no
  /// money moves here and nothing is sold.
  Future<bool> listPlayer({
    required String seasonId,
    required String uid,
    required int clubId,
    required String playerId,
    required int askPrice,
    required int round,
  }) async {
    try {
      await registerManager(seasonId, uid, clubId);
      await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('listings')
          .doc(playerId)
          .set({
            'seller_club_id': clubId,
            'ask_price': askPrice,
            'listed_round': round,
            'sold': false,
          });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Asks the server to buy a listed player for this club. The server settles
  /// it; the app never moves the money or the player itself.
  Future<bool> requestPurchase({
    required String seasonId,
    required String uid,
    required int clubId,
    required String playerId,
    required int price,
  }) async {
    try {
      await registerManager(seasonId, uid, clubId);
      await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('purchase_intents')
          .doc(playerId)
          .set({
            'player_id': playerId,
            'buyer_club_id': clubId,
            'buyer_uid': uid,
            'price': price,
            'status': 'open',
          });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Puts a number on another club's player. The phone only asks; the server
  /// decides, and no money moves here.
  Future<bool> placeOffer({
    required String seasonId,
    required String uid,
    required int clubId,
    required String playerId,
    required int sellerClubId,
    required int amount,
    required String offerId,
    required int round,
  }) async {
    try {
      await registerManager(seasonId, uid, clubId);
      await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('offers')
          .doc(offerId)
          .set({
            'player_id': playerId,
            'from_club_id': clubId,
            'to_club_id': sellerClubId,
            'from_uid': uid,
            'amount': amount,
            'proposed_by_club_id': clubId,
            'round': round,
            'status': 'open',
          });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// accept | reject | counter | withdraw on a number that is on the table.
  /// The answer is a request the server applies; the phone never settles it.
  Future<bool> answerOffer({
    required String seasonId,
    required String uid,
    required int clubId,
    required String offerId,
    required String decision,
    int? amount,
  }) async {
    try {
      await registerManager(seasonId, uid, clubId);
      await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('offer_answers')
          .doc(offerId)
          .set({
            'offer_id': offerId,
            'club_id': clubId,
            'decision': decision,
            if (amount != null) 'amount': amount,
          });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// One line in the league chat. The phone writes only its own messages.
  Future<bool> sendLeagueMessage({
    required String seasonId,
    required String uid,
    required int clubId,
    required String managerAr,
    required String managerEn,
    required String text,
  }) async {
    try {
      await registerManager(seasonId, uid, clubId);
      await _db.collection('leagues').doc(seasonId).collection('chat').add({
        'uid': uid,
        'club_id': clubId,
        'manager_ar': managerAr,
        'manager_en': managerEn,
        'text': text,
        'at': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The last [limit] lines of the league chat, oldest first.
  Future<List<Map<String, dynamic>>> leagueChat({
    required String seasonId,
    int limit = 50,
  }) async {
    try {
      final snap = await _db
          .collection('leagues')
          .doc(seasonId)
          .collection('chat')
          .orderBy('at', descending: true)
          .limit(limit)
          .get(const GetOptions(source: Source.server));
      return [
        for (final d in snap.docs)
          {'id': d.id, ...d.data(), 'at_ms': _millis(d.data()['at'])},
      ];
    } catch (_) {
      return const [];
    }
  }

  int _millis(Object? v) {
    if (v is Timestamp) return v.millisecondsSinceEpoch;
    if (v is int) return v;
    return 0;
  }

  Future<String?> submitRoundLineup({
    required String seasonId,
    required int round,
    required int clubId,
    required String uid,
    required String payload,
  }) async {
    final scope = _db
        .collection('leagues')
        .doc(seasonId)
        .collection('lineup_rounds')
        .doc('$round');
    try {
      final gate = await scope.get(const GetOptions(source: Source.server));
      if (!gate.exists || gate.data()?['accepting'] != true) return null;
      final close = gate.data()?['kickoff_at'];
      if (close is! Timestamp || !appNow().isBefore(close.toDate()))
        return null;
      await scope.collection('clubs').doc('$clubId').set({
        'uid': uid,
        'round': round,
        'lineup_json': payload,
        'saved_at': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (e) {
      return 'LINEUP_NOT_SUBMITTED';
    }
  }

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  /// Removes this manager's saved game, so the next launch opens on the club
  /// pick with nothing carried over.
  Future<bool> clear(String uid) async {
    try {
      await _user(uid).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<GameState?> load(String uid) async {
    try {
      final snap = await _user(uid).get();
      if (!snap.exists) return null;
      final d = snap.data() ?? const {};
      return GameState(
        clubId: (d['club_id'] as num?)?.toInt(),
        round: (d['round'] as num?)?.toInt() ?? 1,
        results: Map<String, String>.from(
          (d['results'] as Map?)?.cast<String, String>() ?? const {},
        ),
        lineup: Map<String, String>.from(
          (d['lineup'] as Map?)?.cast<String, String>() ?? const {},
        ),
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
        trainingSlots:
            (d['training_slots'] as Map?)?.map(
              (k, v) => MapEntry('$k', '$v'),
            ) ??
            const {},
        specialists: Map<String, String>.from(
          (d['specialists'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ??
              const {},
        ),
        cup: (d['cup'] as List?)?.map((e) => '$e').toList() ?? const [],
        cupRound: (d['cup_round'] as num?)?.toInt() ?? 0,
        cupSettled:
            (d['cup_settled'] as List?)
                ?.map((e) => int.tryParse('$e') ?? 0)
                .where((e) => e > 0)
                .toList() ??
            const [],
        cupChampion: (d['cup_champion'] as num?)?.toInt(),
        superHome: (d['super_home'] as num?)?.toInt(),
        superAway: (d['super_away'] as num?)?.toInt(),
        superHomeGoals: (d['super_hg'] as num?)?.toInt(),
        superAwayGoals: (d['super_ag'] as num?)?.toInt(),
        superWinner: (d['super_winner'] as num?)?.toInt(),
        budget: (d['budget'] as num?)?.toInt() ?? Economy.startingBudget,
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
          (d['asks'] as Map?)?.map(
                (k, v) => MapEntry('$k', (v as num).toInt()),
              ) ??
              const {},
        ),
        offers: (d['offers'] as List?)?.map((e) => '$e').toList() ?? const [],
        lastPosition: (d['last_position'] as num?)?.toInt() ?? 0,
        managerName: d['manager_name'] as String?,
        clubNicknameAr: d['club_name_ar'] as String?,
        clubNicknameEn: d['club_name_en'] as String?,
        recentDeals: (d['recent_deals'] as List?)?.map((e) => '$e').toList() ?? const [],
        resigned: d['resigned'] == true,
        bought: (d['bought'] as List?)?.map((e) => '$e').toList() ?? const [],
        sold: (d['sold'] as List?)?.map((e) => '$e').toList() ?? const [],
        schemaVersion: (d['schema_version'] as num?)?.toInt() ?? 1,
        sessions: ((d['sessions'] as List?) ?? const [])
            .map((e) => '$e')
            .toList(),
        trainPoints:
            (d['train_points'] as Map?)?.map(
              (k, v) => MapEntry('$k', (v as num?)?.toInt() ?? 0),
            ) ??
            const {},
        devPoints: (d['dev_points'] as num?)?.toInt() ?? 3,
        boosts: Map<String, int>.from(
          (d['boosts'] as Map?)?.map(
                (k, v) => MapEntry('$k', (v as num).toInt()),
              ) ??
              const {},
        ),
        seasonStart: d['season_start'] as String?,
        lastPlayedDay: d['last_played_day'] as String?,
        friendliesDay: d['friendlies_day'] as String?,
        friendliesToday: (d['friendlies_today'] as num?)?.toInt() ?? 0,
        friendlyLog: (d['friendly_log'] as List?)?.map((e) => '$e').toList() ??
            const [],
        lastTickDayNo: (d['last_tick_day'] as num?)?.toInt() ?? 0,
        lastOfficialRound: (d['last_official_round'] as num?)?.toInt() ?? 0,
        matchWatched: (d['match_watched'] as bool?) ?? false,
        scoutEnds: (d['scout_ends'] as num?)?.toInt(),
        scoutRound: (d['scout_round'] as num?)?.toInt(),
        stadiumName: d['stadium_name'] as String?,
        ratingSum: ((d['rating_sum'] as Map?) ?? const {}).map(
          (k, v) => MapEntry('$k', (v as num).toDouble()),
        ),
        ratingGames: ((d['rating_games'] as Map?) ?? const {}).map(
          (k, v) => MapEntry('$k', (v as num).toInt()),
        ),
        legendSeen: ((d['legend_seen'] as List?) ?? const [])
            .map((e) => '$e')
            .toList(),
        legendDropRound: (d['legend_drop_round'] as num?)?.toInt() ?? 0,
        scoutIds: ((d['scout_ids'] as List?) ?? const [])
            .map((e) => '$e')
            .toList(),
        claimedMissions:
            (d['missions_claimed'] as List?)?.map((e) => '$e').toList() ??
            const [],
        seasonClubIds:
            (d['season_club_ids'] as List?)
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
        'schema_version': s.schemaVersion,
        'sessions': s.sessions,
        'train_points': s.trainPoints,
        'specialists': s.specialists,
        'cup': s.cup,
        'cup_round': s.cupRound,
        'cup_settled': s.cupSettled,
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
        'offers': s.offers,
        'last_position': s.lastPosition,
        'manager_name': s.managerName,
        'club_name_ar': s.clubNicknameAr,
        'club_name_en': s.clubNicknameEn,
        'recent_deals': s.recentDeals,
        'resigned': s.resigned,
        'bought': s.bought,
        'sold': s.sold,
        'dev_points': s.devPoints,
        'boosts': s.boosts,
        'season_start': s.seasonStart,
        'last_played_day': s.lastPlayedDay,
        'friendlies_day': s.friendliesDay,
        'friendlies_today': s.friendliesToday,
        'friendly_log': s.friendlyLog,
        'last_tick_day': s.lastTickDayNo,
        'last_official_round': s.lastOfficialRound,
        'match_watched': s.matchWatched,
        'scout_ends': s.scoutEnds,
        'scout_round': s.scoutRound,
        'stadium_name': s.stadiumName,
        'scout_ids': s.scoutIds,
        'rating_sum': s.ratingSum,
        'rating_games': s.ratingGames,
        'legend_seen': s.legendSeen,
        'legend_drop_round': s.legendDropRound,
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
}
