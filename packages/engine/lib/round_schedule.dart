/// When each round of the league is played, worked out from the season's own
/// start date so the server and every phone agree.
library;

/// The hour a round kicks off, local to the season's start date.
const int kickoffHour = 21;

/// The days of preparation between the first manager taking a club and the
/// first round. محمد's rule, 22 December 2026.
const int prepDays = 3;

/// Kick-off for a round: the season's first day at [kickoffHour], then one
/// round a day.
DateTime kickoffOfRound(DateTime seasonStart, int round) => DateTime(
  seasonStart.year,
  seasonStart.month,
  seasonStart.day,
  kickoffHour,
).add(Duration(days: prepDays + round - 1));

/// The round the server should play now, or null when nothing is due.
///
/// The earliest round whose kick-off has passed and whose result is not
/// written yet. Rounds already resolved are skipped, so a missed night is
/// caught up the next time the job runs.
int? dueRound({
  required DateTime seasonStart,
  required DateTime now,
  required int rounds,
  required Set<int> resolved,
}) {
  for (var r = 1; r <= rounds; r++) {
    if (resolved.contains(r)) continue;
    if (!now.isBefore(kickoffOfRound(seasonStart, r))) return r;
  }
  return null;
}
