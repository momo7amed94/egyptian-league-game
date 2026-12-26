import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

/// The twenty clubs of the 2026-27 Egyptian Premier League, as the 365scores
/// table lists them. A name that drifts from this list is a data bug.
const _expected = <int, String>{
  44664: 'بيراميدز',
  7: 'الأهلي',
  664: 'الزمالك',
  3963: 'الاتحاد السكندري',
  57439: 'سيراميكا كليوباترا',
  68770: 'مودرن سبورت',
  47010: 'زد',
  9094: 'المصري',
  9218: 'إنبي',
  3369: 'المقاولون العرب',
  62448: 'البنك الأهلي',
  23387: 'سموحة',
  13446: 'غزل المحلة',
  18234: 'وادي دجلة',
  24297: 'القناة',
  9219: 'طلائع الجيش',
  39575: 'أبو قير للأسمدة',
  10957: 'بتروجت',
  16216: 'بترول أسيوط',
  20572: 'الجونة',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the league is the twenty real clubs, with their right names', () async {
    final s = AppState.I;
    await s.loadDemo();
    expect(s.clubs.length, 20);
    for (final entry in _expected.entries) {
      final club = s.clubs.where((c) => c.id == entry.key);
      expect(club.length, 1, reason: 'club ${entry.key} is in the league');
      expect(club.first.ar, entry.value,
          reason: 'club ${entry.key} is ${entry.value}');
    }
    // and the shipped data file says the same
    final raw = jsonDecode(File('assets/data/league.json').readAsStringSync())
        as Map<String, dynamic>;
    final clubs = (raw['clubs'] as List).cast<Map<String, dynamic>>();
    expect(clubs.length, 20);
    for (final c in clubs) {
      expect(_expected[c['id'] as int], c['ar'],
          reason: 'league.json keeps ${_expected[c['id'] as int]} for ${c['id']}');
    }
  });
}
