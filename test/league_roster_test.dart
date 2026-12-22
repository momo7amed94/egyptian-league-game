import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/models.dart';
import 'package:egyptleague/data/repository.dart';

LeagueData _roster() {
  final raw = File('assets/data/league.json').readAsStringSync();
  return LeagueData.fromJson(json.decode(raw) as Map<String, dynamic>);
}

void main() {
  test('an empty server still shows the whole league', () {
    final roster = _roster();
    final merged = mergeLeague(const LeagueData(season: '2026/2027', clubs: []), roster);
    expect(merged.clubs.length, 21);
    expect(merged.clubs.map((c) => c.ar).toSet().length, 21);
    expect(merged.clubs.every((c) => c.players.isNotEmpty), isTrue);
  });

  test('a claim with no players does not shrink the league', () {
    final roster = _roster();
    final claimed = Club(
      id: roster.clubs.first.id,
      ar: '',
      en: '',
      players: const [],
    );
    final merged = mergeLeague(
      LeagueData(season: '2026/2027', clubs: [claimed]),
      roster,
    );
    expect(merged.clubs.length, 21);
    expect(
      merged.clubs.firstWhere((c) => c.id == claimed.id).players.isNotEmpty,
      isTrue,
    );
  });

  test('the server wins when it has the club with its players', () {
    final roster = _roster();
    final fromServer = Club(
      id: roster.clubs.first.id,
      ar: 'اسم من السيرفر',
      en: 'Server name',
      players: roster.clubs.first.players,
    );
    final merged = mergeLeague(
      LeagueData(season: '2026/2027', clubs: [fromServer]),
      roster,
    );
    expect(merged.clubs.firstWhere((c) => c.id == fromServer.id).ar, 'اسم من السيرفر');
    expect(merged.clubs.length, 21);
  });
}
