import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/engine/engine.dart';
import 'package:egyptleague/engine/live_match.dart';

TeamSetup setup(int id, double rating, {bool human = false}) => TeamSetup(
      clubId: id,
      nameAr: 'club$id',
      nameEn: 'club$id',
      squadRating: rating,
      xiRating: rating,
      human: human,
    );

List<PlayerPick> xi(int club, {int rating = 65}) => [
      for (var i = 0; i < 11; i++)
        PlayerPick('${club}_$i', 'p$club$i', 'p$club$i', i == 0 ? 'GK' : (i < 5 ? 'DEF' : (i < 8 ? 'MID' : 'FWD')), rating),
    ];

List<PlayerPick> bench(int club, {int rating = 60}) => [
      for (var i = 11; i < 18; i++)
        PlayerPick('${club}_$i', 'p$club$i', 'p$club$i', i < 12 ? 'GK' : 'MID', rating),
    ];

LiveMatch build({int? seed}) => LiveMatch(
      fixture: const Fixture(1, 10, 20),
      home: LiveTeam(setup: setup(10, 66, human: true), onPitch: xi(10), bench: bench(10)),
      away: LiveTeam(setup: setup(20, 62), onPitch: xi(20), bench: bench(20)),
      seed: seed,
    );

void main() {
  test('a live match plays ninety minutes and finishes', () {
    final m = build();
    m.advanceTo(90);
    expect(m.finished, isTrue);
    expect(m.events.any((e) => e.type == 'fulltime'), isTrue);
    final r = m.toResult();
    expect(r.homeId, 10);
    expect(r.homeGoals, m.homeGoals);
  });

  test('five substitutions are allowed and the sixth is refused', () {
    final m = build();
    m.advanceTo(10);
    for (var i = 0; i < 5; i++) {
      final ok = m.substitute(homeSide: true, outId: '10_${i + 1}', inId: '10_${11 + i}');
      expect(ok, isTrue, reason: 'sub ${i + 1}');
    }
    expect(m.home.subsLeft, 0);
    expect(m.substitute(homeSide: true, outId: '10_6', inId: '10_16'), isFalse);
  });

  test('three windows: a fourth separate minute is refused', () {
    final m = build();
    m.advanceTo(10);
    expect(m.substitute(homeSide: true, outId: '10_1', inId: '10_11'), isTrue);
    m.advanceTo(20);
    expect(m.substitute(homeSide: true, outId: '10_2', inId: '10_12'), isTrue);
    m.advanceTo(30);
    expect(m.substitute(homeSide: true, outId: '10_3', inId: '10_13'), isTrue);
    expect(m.home.windowsLeft, 0);
    m.advanceTo(40);
    expect(m.substitute(homeSide: true, outId: '10_4', inId: '10_14'), isFalse);
  });

  test('two substitutions in the same minute spend one window', () {
    final m = build();
    m.advanceTo(60);
    expect(m.substitute(homeSide: true, outId: '10_1', inId: '10_11'), isTrue);
    expect(m.substitute(homeSide: true, outId: '10_2', inId: '10_12'), isTrue);
    expect(m.home.windowsUsed, 1);
    expect(m.home.subsMade, 2);
  });

  test('a substitution changes the eleven and its rating', () {
    final m = build();
    final before = m.home.xiRating;
    m.advanceTo(50);
    m.substitute(homeSide: true, outId: '10_3', inId: '10_11');
    expect(m.home.onPitch.any((p) => p.id == '10_11'), isTrue);
    expect(m.home.onPitch.any((p) => p.id == '10_3'), isFalse);
    expect(m.home.xiRating, lessThan(before));
  });

  test('the same seed plays the same match', () {
    final a = build(seed: 99)..advanceTo(90);
    final b = build(seed: 99)..advanceTo(90);
    expect(a.homeGoals, b.homeGoals);
    expect(a.awayGoals, b.awayGoals);
  });
}
