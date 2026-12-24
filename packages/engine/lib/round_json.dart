import 'engine.dart';
import 'round.dart';

RoundInput parseRoundInput(Map<String, dynamic> input) {
  final clubs = <int, ClubRoundInput>{};
  for (final c in (input['clubs'] as List)) {
    final m = c as Map<String, dynamic>;
    final id = m['club_id'] as int;
    clubs[id] = ClubRoundInput(
      clubId: id,
      setup: TeamSetup(
        clubId: id,
        nameAr: (m['name_ar'] as String?) ?? '',
        nameEn: (m['name_en'] as String?) ?? '',
        squadRating: (m['squad_rating'] as num).toDouble(),
        xiRating: (m['xi_rating'] as num).toDouble(),
        defRating: (m['def_rating'] as num?)?.toDouble(),
        midRating: (m['mid_rating'] as num?)?.toDouble(),
        attRating: (m['att_rating'] as num?)?.toDouble(),
        tactic: (m['tactic'] as String?) ?? 'balanced',
        press: (m['press'] as String?) ?? 'mid',
        styleBonus: (m['style_bonus'] as num?)?.toDouble() ?? 0,
        tackling: (m['tackling'] as num?)?.toInt() ?? 1,
        human: (m['human'] as bool?) ?? false,
        positionPenalty: (m['position_penalty'] as num?)?.toDouble() ?? 0,
        defCount: (m['def_count'] as num?)?.toInt() ?? 4,
        midCount: (m['mid_count'] as num?)?.toInt() ?? 4,
        attCount: (m['att_count'] as num?)?.toInt() ?? 2,
        plan: (m['plan'] as String?) ?? 'passing',
        attackBonus: (m['attack_bonus'] as num?)?.toDouble() ?? 0,
        defenceBonus: (m['defence_bonus'] as num?)?.toDouble() ?? 0,
        offsideTrap: (m['offside_trap'] as bool?) ?? false,
        manMarking: (m['man_marking'] as bool?) ?? false,
      ),
      squad: [
        for (final p in (m['squad'] as List))
          PlayerPick(
            (p as Map)['id'] as String,
            (p['name_ar'] as String?) ?? '',
            (p['name_en'] as String?) ?? '',
            (p['group'] as String?) ?? 'MID',
            (p['rating'] as num).toInt(),
          ),
      ],
      bench: [
        for (final p in ((m['bench'] as List?) ?? const []))
          PlayerPick(
            (p as Map)['id'] as String,
            (p['name_ar'] as String?) ?? '',
            (p['name_en'] as String?) ?? '',
            (p['group'] as String?) ?? 'MID',
            (p['rating'] as num).toInt(),
          ),
      ],
      pitchBoost: (m['pitch_boost'] as num?)?.toDouble() ?? 0,
    );
  }
  return RoundInput(
    round: input['round'] as int,
    neutral: input['neutral'] == true,
    refereeStrictness: (input['referee'] as num?)?.toInt() ?? 2,
    fixtures: [
      for (final f in (input['fixtures'] as List))
        Fixture(
          (f as Map)['round'] as int,
          f['home_id'] as int,
          f['away_id'] as int,
        ),
    ],
    clubs: clubs,
  );
}

/// Wire data for the current selected XI and the tactics applied to it.
Map<String, Object> clubRoundJson(ClubRoundInput club) {
  final setup = club.setup;
  Map<String, Object> player(PlayerPick p) => {
    'id': p.id,
    'name_ar': p.nameAr,
    'name_en': p.nameEn,
    'group': p.group,
    'rating': p.rating,
  };
  return {
    'club_id': club.clubId,
    'name_ar': setup.nameAr,
    'name_en': setup.nameEn,
    'squad_rating': setup.squadRating,
    'xi_rating': setup.xiRating,
    'def_rating': setup.defRating,
    'mid_rating': setup.midRating,
    'att_rating': setup.attRating,
    'tactic': setup.tactic,
    'press': setup.press,
    'style_bonus': setup.styleBonus,
    'tackling': setup.tackling,
    'human': setup.human,
    'position_penalty': setup.positionPenalty,
    'def_count': setup.defCount,
    'mid_count': setup.midCount,
    'att_count': setup.attCount,
    'plan': setup.plan,
    'attack_bonus': setup.attackBonus,
    'defence_bonus': setup.defenceBonus,
    'offside_trap': setup.offsideTrap,
    'man_marking': setup.manMarking,
    'pitch_boost': club.pitchBoost,
    'squad': club.squad.map(player).toList(),
    'bench': club.bench.map(player).toList(),
  };
}

/// The same round, written back out: what the phone sends to the server so the
/// server can play the round exactly once for everyone.
Map<String, Object> roundInputJson(RoundInput input) => {
  'round': input.round,
  'neutral': input.neutral,
  'referee': input.refereeStrictness,
  'fixtures': [
    for (final f in input.fixtures)
      {'round': f.round, 'home_id': f.homeId, 'away_id': f.awayId},
  ],
  'clubs': [
    for (final c in input.clubs.values) clubRoundJson(c),
  ],
};
