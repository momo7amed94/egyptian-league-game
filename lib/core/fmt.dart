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
  if (v.abs() >= 1000000) return egpShort(v);
  return '${_group(v)} ج.م';
}

/// signed amount: the sign sits before the number, the unit after it
String egpSigned(int v) =>
    '${v < 0 ? '−' : '+'} ${egp(v.abs())}';

/// compact amount for dense rows: 12.5M ج.م
String egpShort(int? v) {
  if (v == null) return '—';
  if (v >= 1000000) {
    final m = v / 1000000;
    final t = m == m.roundToDouble() ? m.toStringAsFixed(0) : m.toStringAsFixed(1);
    return '$t مليون ج.م';
  }
  if (v >= 1000) return '${(v / 1000).round()} ألف ج.م';
  return '$v ج.م';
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
