import 'models.dart';

/// The Egyptian league's legends, one card per man, drawn from the sourced
/// list of 18 December 2026 (40 players, 1990 to 2025).
///
/// Each card is built on his best season here: the age is the age he was in
/// that season and the rating is what his level in that period deserved, not
/// his reputation today. Mohamed Salah enters at 19 on his Maqawloon spell.
/// Nothing is invented: every rating and age comes from the sourced list.
///
/// One gap, deliberately left visible: the source is Arabic only, so the
/// English name field carries the Arabic name until a transliteration is
/// approved. The English toggle therefore shows Arabic names for legends.
class LegendPool {
  /// A legend costs his value plus this: the pool is meant to be expensive.
  static const int priceSurcharge = 2000000;

  /// How many legends drop into the market at once: four or five, drawn at
  /// random, from one pot. No templates, no fixed order.
  static const int minGroup = 4;
  static const int maxGroup = 5;

  static const List<Player> all = [
  Player(id: 'legend01', ar: 'حسام حسن', en: 'حسام حسن', posAr: 'مهاجم صريح', pos: 'مهاجم صريح', grp: 'FWD', age: 30, nat: 'EG', shirt: 1, value: 0, rating: 93, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend02', ar: 'إبراهيم حسن', en: 'إبراهيم حسن', posAr: 'جناح أيمن', pos: 'جناح أيمن', grp: 'MID', age: 30, nat: 'EG', shirt: 2, value: 0, rating: 86, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend03', ar: 'أحمد الكاس', en: 'أحمد الكاس', posAr: 'مهاجم', pos: 'مهاجم', grp: 'FWD', age: 30, nat: 'EG', shirt: 3, value: 0, rating: 85, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend04', ar: 'خالد الغندور', en: 'خالد الغندور', posAr: 'وسط مركزي', pos: 'وسط مركزي', grp: 'MID', age: 24, nat: 'EG', shirt: 4, value: 0, rating: 83, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend05', ar: 'أحمد شوبير', en: 'أحمد شوبير', posAr: 'حارس مرمى', pos: 'حارس مرمى', grp: 'GK', age: 34, nat: 'EG', shirt: 5, value: 0, rating: 84, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend06', ar: 'نادر السيد', en: 'نادر السيد', posAr: 'حارس مرمى', pos: 'حارس مرمى', grp: 'GK', age: 23, nat: 'EG', shirt: 6, value: 0, rating: 82, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend07', ar: 'عبد الستار صبري', en: 'عبد الستار صبري', posAr: 'صانع ألعاب', pos: 'صانع ألعاب', grp: 'MID', age: 22, nat: 'EG', shirt: 7, value: 0, rating: 80, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend08', ar: 'حازم إمام', en: 'حازم إمام', posAr: 'صانع ألعاب', pos: 'صانع ألعاب', grp: 'MID', age: 27, nat: 'EG', shirt: 8, value: 0, rating: 82, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend09', ar: 'عبد الحليم علي', en: 'عبد الحليم علي', posAr: 'مهاجم صريح', pos: 'مهاجم صريح', grp: 'FWD', age: 30, nat: 'EG', shirt: 9, value: 0, rating: 83, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend10', ar: 'محمد بركات', en: 'محمد بركات', posAr: 'جناح أيمن / صانع ألعاب', pos: 'جناح أيمن / صانع ألعاب', grp: 'MID', age: 28, nat: 'EG', shirt: 10, value: 0, rating: 89, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend11', ar: 'محمد أبو تريكة', en: 'محمد أبو تريكة', posAr: 'صانع ألعاب / مهاجم ثاني', pos: 'صانع ألعاب / مهاجم ثاني', grp: 'FWD', age: 27, nat: 'EG', shirt: 11, value: 0, rating: 95, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend12', ar: 'وائل جمعة', en: 'وائل جمعة', posAr: 'قلب دفاع', pos: 'قلب دفاع', grp: 'DEF', age: 30, nat: 'EG', shirt: 12, value: 0, rating: 87, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend13', ar: 'عصام الحضري', en: 'عصام الحضري', posAr: 'حارس مرمى', pos: 'حارس مرمى', grp: 'GK', age: 33, nat: 'EG', shirt: 13, value: 0, rating: 87, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend14', ar: 'عمرو زكي', en: 'عمرو زكي', posAr: 'مهاجم صريح', pos: 'مهاجم صريح', grp: 'FWD', age: 23, nat: 'EG', shirt: 14, value: 0, rating: 82, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend15', ar: 'محمد حمص', en: 'محمد حمص', posAr: 'وسط مركزي', pos: 'وسط مركزي', grp: 'MID', age: 26, nat: 'EG', shirt: 15, value: 0, rating: 81, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend16', ar: 'عماد متعب', en: 'عماد متعب', posAr: 'مهاجم صريح', pos: 'مهاجم صريح', grp: 'FWD', age: 24, nat: 'EG', shirt: 16, value: 0, rating: 84, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend17', ar: 'حسني عبد ربه', en: 'حسني عبد ربه', posAr: 'وسط مركزي', pos: 'وسط مركزي', grp: 'MID', age: 23, nat: 'EG', shirt: 17, value: 0, rating: 84, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend18', ar: 'أحمد حسن', en: 'أحمد حسن', posAr: 'وسط مركزي', pos: 'وسط مركزي', grp: 'MID', age: 33, nat: 'EG', shirt: 18, value: 0, rating: 88, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend19', ar: 'سيد معوض', en: 'سيد معوض', posAr: 'ظهير أيسر', pos: 'ظهير أيسر', grp: 'DEF', age: 31, nat: 'EG', shirt: 19, value: 0, rating: 81, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend20', ar: 'أحمد فتحي', en: 'أحمد فتحي', posAr: 'ظهير أيمن', pos: 'ظهير أيمن', grp: 'DEF', age: 25, nat: 'EG', shirt: 20, value: 0, rating: 85, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend21', ar: 'أحمد عيد عبد الملك', en: 'أحمد عيد عبد الملك', posAr: 'صانع ألعاب مهاجم', pos: 'صانع ألعاب مهاجم', grp: 'FWD', age: 30, nat: 'EG', shirt: 21, value: 0, rating: 81, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend22', ar: 'محمد ناجي جدو', en: 'محمد ناجي جدو', posAr: 'مهاجم', pos: 'مهاجم', grp: 'FWD', age: 25, nat: 'EG', shirt: 22, value: 0, rating: 80, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend23', ar: 'شيكابالا (محمود عبد الرازق)', en: 'شيكابالا (محمود عبد الرازق)', posAr: 'جناح / صانع ألعاب', pos: 'جناح / صانع ألعاب', grp: 'MID', age: 25, nat: 'EG', shirt: 23, value: 0, rating: 86, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend24', ar: 'محمد صلاح', en: 'محمد صلاح', posAr: 'جناح أيمن', pos: 'جناح أيمن', grp: 'MID', age: 19, nat: 'EG', shirt: 24, value: 0, rating: 83, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend25', ar: 'محمد النني', en: 'محمد النني', posAr: 'وسط مدافع', pos: 'وسط مدافع', grp: 'MID', age: 20, nat: 'EG', shirt: 25, value: 0, rating: 78, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend26', ar: 'أحمد حسن مكي', en: 'أحمد حسن مكي', posAr: 'مهاجم', pos: 'مهاجم', grp: 'FWD', age: 27, nat: 'EG', shirt: 26, value: 0, rating: 79, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend27', ar: 'عبد الله السعيد', en: 'عبد الله السعيد', posAr: 'صانع ألعاب', pos: 'صانع ألعاب', grp: 'MID', age: 30, nat: 'EG', shirt: 27, value: 0, rating: 88, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend28', ar: 'وليد سليمان', en: 'وليد سليمان', posAr: 'صانع ألعاب / جناح', pos: 'صانع ألعاب / جناح', grp: 'MID', age: 31, nat: 'EG', shirt: 28, value: 0, rating: 84, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend29', ar: 'أحمد حجازي', en: 'أحمد حجازي', posAr: 'قلب دفاع', pos: 'قلب دفاع', grp: 'DEF', age: 26, nat: 'EG', shirt: 29, value: 0, rating: 80, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend30', ar: 'أحمد الشناوي', en: 'أحمد الشناوي', posAr: 'حارس مرمى', pos: 'حارس مرمى', grp: 'GK', age: 26, nat: 'EG', shirt: 30, value: 0, rating: 81, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend31', ar: 'حسام عاشور', en: 'حسام عاشور', posAr: 'وسط مدافع', pos: 'وسط مدافع', grp: 'MID', age: 24, nat: 'EG', shirt: 31, value: 0, rating: 82, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend32', ar: 'محمد الشناوي', en: 'محمد الشناوي', posAr: 'حارس مرمى', pos: 'حارس مرمى', grp: 'GK', age: 32, nat: 'EG', shirt: 32, value: 0, rating: 85, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend33', ar: 'محمد شريف', en: 'محمد شريف', posAr: 'مهاجم صريح', pos: 'مهاجم صريح', grp: 'FWD', age: 25, nat: 'EG', shirt: 33, value: 0, rating: 82, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend34', ar: 'مصطفى محمد', en: 'مصطفى محمد', posAr: 'مهاجم صريح', pos: 'مهاجم صريح', grp: 'FWD', age: 23, nat: 'EG', shirt: 34, value: 0, rating: 81, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend35', ar: 'مروان حمدي', en: 'مروان حمدي', posAr: 'مهاجم', pos: 'مهاجم', grp: 'FWD', age: 25, nat: 'EG', shirt: 35, value: 0, rating: 78, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend36', ar: 'أحمد سيد زيزو', en: 'أحمد سيد زيزو', posAr: 'جناح أيمن / صانع ألعاب', pos: 'جناح أيمن / صانع ألعاب', grp: 'MID', age: 26, nat: 'EG', shirt: 36, value: 0, rating: 87, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend37', ar: 'إمام عاشور', en: 'إمام عاشور', posAr: 'وسط مركزي', pos: 'وسط مركزي', grp: 'MID', age: 25, nat: 'EG', shirt: 37, value: 0, rating: 82, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend38', ar: 'حسين الشحات', en: 'حسين الشحات', posAr: 'جناح أيمن', pos: 'جناح أيمن', grp: 'MID', age: 31, nat: 'EG', shirt: 38, value: 0, rating: 81, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend39', ar: 'مروان عطية', en: 'مروان عطية', posAr: 'وسط مدافع', pos: 'وسط مدافع', grp: 'MID', age: 26, nat: 'EG', shirt: 39, value: 0, rating: 80, apps: 0, goals: 0, assists: 0),
  Player(id: 'legend40', ar: 'وسام أبو علي', en: 'وسام أبو علي', posAr: 'مهاجم صريح', pos: 'مهاجم صريح', grp: 'FWD', age: 25, nat: 'EG', shirt: 40, value: 0, rating: 82, apps: 0, goals: 0, assists: 0),
  ];

  static Player? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}
