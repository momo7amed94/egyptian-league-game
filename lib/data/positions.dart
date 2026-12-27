/// The twelve positions the game plays with, and how every name we hold turns
/// into one of them.
///
/// المصدر: قايمة مراكز FM24 (GK, DC, DL/DR, WBL/WBR, DM, MC, ML/MR, AM, ST)
/// <https://www.fifplay.com/football-manager-2024-player-positions/>، والتسميات
/// العربية من دليل المراكز (ارتكاز · وسط · وسط مهاجم · ظهير · جناح · رأس حربة)
/// <https://goalystats.com/ar/guides/football-positions-and-formations>.
library;

/// The position code, the Arabic name on screen, and the English name the
/// engine and the data files use.
class Pos {
  final String code;
  final String ar;
  final String en;
  const Pos(this.code, this.ar, this.en);
}

const List<Pos> positions = [
  Pos('GK', 'حارس مرمى', 'Goalkeeper'),
  Pos('CB', 'قلب دفاع', 'Centre-Back'),
  Pos('LB', 'ظهير أيسر', 'Left-Back'),
  Pos('RB', 'ظهير أيمن', 'Right-Back'),
  Pos('WB', 'ظهير جناح', 'Wing-Back'),
  Pos('DM', 'ارتكاز', 'Defensive Midfield'),
  Pos('CM', 'وسط ملعب', 'Central Midfield'),
  Pos('AM', 'وسط مهاجم', 'Attacking Midfield'),
  Pos('LM', 'وسط أيسر', 'Left Midfield'),
  Pos('RM', 'وسط أيمن', 'Right Midfield'),
  Pos('LW', 'جناح أيسر', 'Left Winger'),
  Pos('RW', 'جناح أيمن', 'Right Winger'),
  Pos('ST', 'مهاجم صريح', 'Centre-Forward'),
];

Pos? posByCode(String code) {
  for (final p in positions) {
    if (p.code == code) return p;
  }
  return null;
}

/// The name we show for a player's position. Every screen and the pitch use
/// this, so a player never shows a half-broken name from the catalog and the
/// whole game speaks the same twelve positions (محمد، ٢٨ ديسمبر ٢٠٢٦).
String posNameAr(String? posAr, String? pos) {
  final code = codeFromEn(pos) ?? codeFromAr(posAr);
  final p = code == null ? null : posByCode(code);
  if (p != null) return p.ar;
  return (posAr == null || posAr.isEmpty) ? (pos ?? '') : posAr;
}

String posAr(String code) => posByCode(code)?.ar ?? code;

/// Every English name a player or a slot can carry, mapped to the one code.
const Map<String, String> _enToCode = {
  'goalkeeper': 'GK',
  'keeper': 'GK',
  'centre-back': 'CB',
  'center-back': 'CB',
  'centre back': 'CB',
  'center back': 'CB',
  'defender': 'CB',
  'left-back': 'LB',
  'left back': 'LB',
  'right-back': 'RB',
  'right back': 'RB',
  'wing-back': 'WB',
  'left wing-back': 'WB',
  'right wing-back': 'WB',
  'defensive midfield': 'DM',
  'defensive midfielder': 'DM',
  'central midfield': 'CM',
  'central midfielder': 'CM',
  'midfielder': 'CM',
  'attacking midfield': 'AM',
  'attacking midfielder': 'AM',
  'left midfield': 'LM',
  'right midfield': 'RM',
  'left winger': 'LW',
  'right winger': 'RW',
  'winger': 'LW',
  'centre-forward': 'ST',
  'center-forward': 'ST',
  'striker': 'ST',
  'forward': 'ST',
  // the short codes the formations already use
  'gk': 'GK',
  'cb': 'CB',
  'lb': 'LB',
  'rb': 'RB',
  'lwb': 'WB',
  'rwb': 'WB',
  'wb': 'WB',
  'dm': 'DM',
  'cm': 'CM',
  'am': 'AM',
  'amc': 'AM',
  'aml': 'LW',
  'amr': 'RW',
  'lm': 'LM',
  'rm': 'RM',
  'lw': 'LW',
  'rw': 'RW',
  'lf': 'ST',
  'rf': 'ST',
  'st': 'ST',
  'stc': 'ST',
};

/// The Arabic names that are already in the catalog, mapped to one code.
const Map<String, String> _arToCode = {
  'حارس مرمى': 'GK',
  'قلب دفاع': 'CB',
  'قلب الدفاع': 'CB',
  'مدافع': 'CB',
  'ظهير أيسر': 'LB',
  'مدافع أيسر': 'LB',
  'ظهير أيمن': 'RB',
  'مدافع أيمن': 'RB',
  'ظهير جناح': 'WB',
  'وسط مدافع': 'DM',
  'وسط دفاعي': 'DM',
  'لاعب الوسط المحور': 'DM',
  'ارتكاز': 'DM',
  'وسط ملعب': 'CM',
  'وسط': 'CM',
  'لاعب وسط': 'CM',
  'صانع ألعاب': 'AM',
  'صناعة ألعاب': 'AM',
  'لاعب الوسط المهاجم': 'AM',
  'وسط مهاجم': 'AM',
  'صناعة أيسر': 'LW',
  'صناعة أيمن': 'RW',
  'وسط أيسر': 'LM',
  'وسط أيمن': 'RM',
  'جناح أيسر': 'LW',
  'مهاجم أيسر': 'LW',
  'جناح أيمن': 'RW',
  'مهاجم أيمن': 'RW',
  'مهاجم صريح': 'ST',
  'المهاجم الصريح': 'ST',
  'مهاجم': 'ST',
  'رأس حربة': 'ST',
};

String? codeFromEn(String? name) =>
    name == null ? null : _enToCode[name.trim().toLowerCase()];

String? codeFromAr(String? name) =>
    name == null ? null : _arToCode[name.trim()];

/// The group a position sits in, for the shapes that only know three lines.
String groupOf(String code) {
  switch (code) {
    case 'GK':
      return 'GK';
    case 'CB':
    case 'LB':
    case 'RB':
    case 'WB':
      return 'DEF';
    case 'DM':
    case 'CM':
    case 'AM':
    case 'LM':
    case 'RM':
      return 'MID';
    default:
      return 'FWD';
  }
}

/// How far apart two positions are, in the manager's words:
/// 0 = the same job, 1 = the same line with a different job, 2 = the next
/// line, 3 = two lines away, and 4 = outfield player in goal or the reverse.
int positionGap(String slot, String player) {
  if (slot == player) return 0;
  final g1 = groupOf(slot);
  final g2 = groupOf(player);
  if (g1 == 'GK' || g2 == 'GK') return 4;
  // A full-back and a wing-back do the same job; a centre-back and a full-back
  // are the same line but not the same job.
  const near = [
    ['LB', 'WB'],
    ['RB', 'WB'],
    ['LM', 'LW'],
    ['RM', 'RW'],
    ['DM', 'CM'],
    ['CM', 'AM'],
    ['AM', 'LW'],
    ['AM', 'RW'],
    ['LW', 'ST'],
    ['RW', 'ST'],
  ];
  for (final pair in near) {
    if ((pair[0] == slot && pair[1] == player) ||
        (pair[1] == slot && pair[0] == player)) {
      return 1;
    }
  }
  const lineOf = {
    'CB': 0, 'LB': 0, 'RB': 0, 'WB': 0, //
    'DM': 1, 'CM': 1, 'LM': 1, 'RM': 1, //
    'AM': 2, 'LW': 2, 'RW': 2, 'ST': 2,
  };
  final a = lineOf[slot];
  final b = lineOf[player];
  if (a == null || b == null) return 2;
  final d = (a - b).abs();
  if (d == 0) return 1;
  return d == 1 ? 2 : 3;
}
