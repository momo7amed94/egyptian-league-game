import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/models.dart';

void main() {
  test('second division asset parses', () {
    final raw = File('assets/data/second_division.json').readAsStringSync();
    final d = LeagueData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(d.clubs.length, greaterThanOrEqualTo(3));
    expect(d.clubs.first.players.length, greaterThanOrEqualTo(11));
  });
}
