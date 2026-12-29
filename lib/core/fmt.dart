String _group(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${v < 0 ? '−' : ''}${b.toString()}';
}

/// Egyptian pounds, one shape everywhere: 150 ج.م under a million,
/// 4.5 مليون ج.م above it.
String egp(int? v) {
  if (v == null) return '—';
  final body =
      v.abs() >= 1000000 ? egpShort(v) : '${_group(v)} جنيه';
  // keep the amount and its unit in one left-to-right run inside Arabic text
  return '\u2066$body\u2069';
}

/// The exact amount, always spelled out in full (1,450,000 جنيه), for sums
/// that have to add up on screen. egp() shortens anything over a million.
String egpExact(int? v) {
  if (v == null) return '—';
  return '\u2066${_group(v)} جنيه\u2069';
}

/// signed amount: the sign sits before the number, the unit after it
String egpSigned(int v) =>
    '\u2066${v < 0 ? '−' : '+'} ${v.abs() >= 1000000 ? egpShort(v.abs()) : '${_group(v.abs())} جنيه'}\u2069';

/// compact amount for dense rows: 12.5M ج.م
String egpShort(int? v) {
  if (v == null) return '—';
  if (v >= 1000000) {
    final m = v / 1000000;
    final t = m == m.roundToDouble() ? m.toStringAsFixed(0) : m.toStringAsFixed(1);
    return '$t مليون جنيه';
  }
  if (v >= 1000) return '${(v / 1000).round()} ألف جنيه';
  return '$v جنيه';
}

String money(int? eur) {
  if (eur == null) return '—';
  return egp(eur);
}

String moneyShort(int? eur) {
  if (eur == null) return '—';
  if (eur >= 1000000) {
    final v = eur / 1000000;
    final t = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return '${t}M';
  }
  if (eur >= 1000) return '${(eur / 1000).round()}K';
  return '$eur';
}

String num0(num? v) {
  if (v == null) return '—';
  if (v is double && v == v.roundToDouble()) return v.toStringAsFixed(0);
  return v.toString();
}

String rating1(double? v) {
  if (v == null) return '—';
  return v.toStringAsFixed(1);
}

String ageOf(int? age) => age == null ? '—' : '$age';

/// Percent inside Arabic text: wrapped in a left-to-right isolate so the
/// number and the sign never flip.
String pct(num v) => '\u2066${v.round()}%\u2069';

/// Arabic count for waiting mission rewards (١، ٢، ٣-١٠، ١١+ each take a
/// different form).
String rewardsReadyAr(int n) {
  if (n == 1) return 'مكافأة واحدة جاهزة للاستلام';
  if (n == 2) return 'مكافأتين جاهزتين للاستلام';
  if (n >= 3 && n <= 10) return '$n مكافآت جاهزة للاستلام';
  return '$n مكافأة جاهزة للاستلام';
}

/// The version the settings screen shows. `test/version_test.dart` keeps it
/// equal to the `version:` line in pubspec.yaml, so it can never drift again.
const String appVersion = '1.9.8+29';

/// The Arabic count of a noun. Arabic changes the noun with the number:
/// one takes the singular, two the dual, three to ten the plural, and eleven
/// and up go back to a singular. Getting this wrong reads as broken Arabic
/// even when every word is spelled right.
String arCount(
  int n, {
  required String one,
  required String two,
  required String few,
  required String many,
}) {
  final x = n.abs();
  if (x == 1) return one;
  if (x == 2) return two;
  if (x >= 3 && x <= 10) return few;
  return many;
}

String arRound(int n) => arCount(n,
    one: 'جولة واحدة', two: 'جولتين', few: '$n جولات', many: '$n جولة');

String arMatch(int n) => arCount(n,
    one: 'ماتش واحد', two: 'ماتشين', few: '$n ماتشات', many: '$n ماتش');

String arPlayer(int n) => arCount(n,
    one: 'لاعب واحد', two: 'لاعبين', few: '$n لاعبين', many: '$n لاعب');

String arDay(int n) => arCount(n,
    one: 'يوم واحد', two: 'يومين', few: '$n أيام', many: '$n يوم');

String arHour(int n) => arCount(n,
    one: 'ساعة واحدة', two: 'ساعتين', few: '$n ساعات', many: '$n ساعة');

String arMinute(int n) => arCount(n,
    one: 'دقيقة واحدة', two: 'دقيقتين', few: '$n دقايق', many: '$n دقيقة');

/// «فاضل ٣ أيام إعداد» / «فاضل يومين» / «فاضل يوم» — the countdown before the
/// first round. Null once the season has started, so the round number shows
/// instead.
String? prepCountdown(int daysLeft, bool arabic) {
  if (daysLeft <= 0) return null;
  if (arabic) {
    if (daysLeft == 1) return 'فاضل يوم';
    if (daysLeft == 2) return 'فاضل يومين';
    return 'فاضل ${arDay(daysLeft)} إعداد';
  }
  return daysLeft == 1
      ? 'One day of preparation left'
      : '$daysLeft days of preparation left';
}

String arSlot(int n) => arCount(n,
    one: 'خانة واحدة', two: 'خانتين', few: '$n خانات', many: '$n خانة');

/// Whether two instants fall on the same calendar day. The screens use it to
/// say «النهاردة» only when it really is today.
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
