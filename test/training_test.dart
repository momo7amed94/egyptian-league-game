import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/data/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> fresh() async {
    final s = AppState.I;
    await s.loadDemo();
    for (var i = 0; i < 6; i++) {
      s.sessions[i] = null;
    }
    s.trainPoints.clear();
    s.boosts.clear();
    s.budget = 60000000;
    s.trainingLevel = 2;
    return s;
  }

  test('age is the biggest factor in what a session is worth', () async {
    final s = await fresh();
    final players = s.club!.players;
    double best = 0;
    for (final p in players) {
      final f = s.ageFactor(p);
      best = f > best ? f : best;
      if ((p.age ?? 26) <= 21) expect(f, 1.4);
      if ((p.age ?? 26) >= 29) expect(f, 0.4);
    }
    expect(best, 1.4);
  });

  test('a better training ground makes every session worth more', () async {
    final s = await fresh();
    final p = s.club!.players.first;
    s.trainingLevel = 0;
    final low = s.sessionPointsFor(p);
    s.trainingLevel = 3;
    final high = s.sessionPointsFor(p);
    expect(high, greaterThan(low));
    expect(s.sessionLength.inMinutes, 75);
  });

  test('100 points turn into +1 on the rating and the counter resets',
      () async {
    final s = await fresh();
    final p = s.club!.players.first;
    final startRating = s.ratingOf(p);
    s.trainPoints[p.id] = 95;
    expect(s.startTraining(4, p), isNull);
    final x = s.sessions[4]!;
    // time is up
    s.sessions[4] = TrainingSession(
      slot: 4,
      coach: 'ANY',
      playerId: p.id,
      startedAt: DateTime.now().subtract(const Duration(hours: 3)),
      endsAt: DateTime.now().subtract(const Duration(minutes: 1)),
      cost: x.cost,
      points: 20,
    );
    s.settleTraining();
    expect(s.ratingOf(p), startRating + 1);
    expect(s.trainPoints[p.id], 15);
    expect(s.readyTrainingCount, 1);
    s.claimTraining(4);
    expect(s.sessions[4], isNull);
  });

  test('cancelling inside five minutes gives the money back', () async {
    final s = await fresh();
    final p = s.club!.players.first;
    final before = s.budget;
    expect(s.startTraining(4, p), isNull);
    expect(s.cancelTraining(4), isTrue);
    expect(s.budget, before);
    expect(s.sessions[4], isNull);
  });
}
