/// The league chat: managers talking to each other inside the game.
///
/// Nothing here is written by the game. Every line is a message a real
/// manager typed, which is why there is no filler and no fake post to make
/// the room look busy.

class LeagueMessage {
  final String id;
  final int clubId;
  final String managerAr;
  final String managerEn;
  final String text;
  final DateTime at;

  const LeagueMessage({
    required this.id,
    required this.clubId,
    required this.managerAr,
    required this.managerEn,
    required this.text,
    required this.at,
  });

  Map<String, Object> toJson() => {
    'club_id': clubId,
    'manager_ar': managerAr,
    'manager_en': managerEn,
    'text': text,
    'at': at.millisecondsSinceEpoch,
  };

  static LeagueMessage? fromJson(String id, Map<String, dynamic> j) {
    final text = '${j['text'] ?? ''}'.trim();
    if (text.isEmpty) return null;
    final millis = (j['at'] as num?)?.toInt() ?? 0;
    return LeagueMessage(
      id: id,
      clubId: (j['club_id'] as num?)?.toInt() ?? -1,
      managerAr: '${j['manager_ar'] ?? ''}',
      managerEn: '${j['manager_en'] ?? ''}',
      text: text,
      at: DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }
}

/// A message nobody can break the screen with: no empty lines, no walls.
const int chatMaxLength = 240;

String? chatRefusal(String text) {
  final t = text.trim();
  if (t.isEmpty) return 'EMPTY';
  if (t.runes.length > chatMaxLength) return 'LONG';
  return null;
}
