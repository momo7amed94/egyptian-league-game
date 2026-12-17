String _normGroup(String g) {
  switch (g) {
    case 'GK':
      return 'GK';
    case 'DF':
    case 'DEF':
      return 'DEF';
    case 'MF':
    case 'MID':
      return 'MID';
    case 'FW':
    case 'FWD':
      return 'FWD';
  }
  return 'MID';
}

class Player {
  final String id;
  final String ar;
  final String en;
  final String posAr;
  final String pos;
  final String grp;
  final String? dob;
  final int? age;
  final String? nat;
  final int? shirt;
  final int? value;
  final int? rating;
  final String? photo;
  final int? apps;
  final int? goals;
  final int? assists;

  const Player({
    required this.id,
    required this.ar,
    required this.en,
    required this.posAr,
    required this.pos,
    required this.grp,
    this.dob,
    this.age,
    this.nat,
    this.shirt,
    this.value,
    this.rating,
    this.photo,
    this.apps,
    this.goals,
    this.assists,
  });

  factory Player.fromJson(Map<String, dynamic> j) => Player(
        id: j['id'] as String,
        ar: (j['ar'] ?? j['en']) as String,
        en: (j['en'] as String?) ?? (j['ar'] as String),
        posAr: (j['posAr'] ?? '') as String,
        pos: (j['pos'] ?? '') as String,
        grp: _normGroup((j['grp'] ?? 'MID') as String),
        dob: j['dob'] as String?,
        age: (j['age'] as num?)?.toInt(),
        nat: j['nat'] as String?,
        shirt: (j['shirt'] as num?)?.toInt(),
        value: (j['value'] as num?)?.toInt(),
        rating: (j['rating'] as num?)?.toInt(),
        photo: j['photo'] as String?,
        apps: (j['apps'] as num?)?.toInt(),
        goals: (j['goals'] as num?)?.toInt(),
        assists: (j['assists'] as num?)?.toInt(),
      );
}

class Club {
  final int id;
  final String ar;
  final String en;
  final String? logo;
  final String? logoUrl;
  final double? rating;
  final List<Player> players;

  const Club({
    required this.id,
    required this.ar,
    required this.en,
    this.logo,
    this.logoUrl,
    this.rating,
    required this.players,
  });

  factory Club.fromJson(Map<String, dynamic> j) => Club(
        id: (j['id'] as num).toInt(),
        ar: j['ar'] as String,
        en: j['en'] as String,
        logo: j['logo'] as String?,
        logoUrl: j['logo_url'] as String?,
        rating: (j['rating'] as num?)?.toDouble(),
        players: (j['players'] as List)
            .map((e) => Player.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  String name(bool ar) => ar ? this.ar : en;

  List<Player> get byRating {
    final l = List<Player>.from(players);
    l.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    return l;
  }

  List<Player> ofGroup(String g) => byRating.where((p) => p.grp == g).toList();
}

class LeagueData {
  final String season;
  final List<Club> clubs;

  const LeagueData({required this.season, required this.clubs});

  factory LeagueData.fromJson(Map<String, dynamic> j) => LeagueData(
        season: j['season'] as String,
        clubs: (j['clubs'] as List)
            .map((e) => Club.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
