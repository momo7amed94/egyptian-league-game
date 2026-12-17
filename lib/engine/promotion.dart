/// Who goes down and who comes up when a season ends.
///
/// The top flight keeps twenty-one clubs. The three clubs that finish lowest go
/// down, three come up from the professional league below, and the league list
/// really changes: the promoted clubs carry their own squads into the new
/// season. The manager's own club is never relegated out of the playable
/// league, because the game only has one division to play in.
library;

class SeasonRollover {
  final List<int> clubs; // next season, in the same order as before
  final List<int> relegated;
  final List<int> promoted;

  const SeasonRollover({
    required this.clubs,
    required this.relegated,
    required this.promoted,
  });
}

/// [tableOrder] is the final table, best first. [poolIds] is the division below.
/// [seed] makes the promoted trio change from season to season but stay the
/// same when the same season is rolled over twice.
SeasonRollover rolloverSeason({
  required List<int> tableOrder,
  required List<int> poolIds,
  required int userClubId,
  required int seed,
  int downCount = 3,
  int upCount = 3,
}) {
  final downIdx = <int>[];
  for (var i = tableOrder.length - 1; i >= 0 && downIdx.length < downCount; i--) {
    if (tableOrder[i] == userClubId) continue; // the manager keeps a league
    downIdx.add(i);
  }
  downIdx.sort(); // keep them in table order so slots and clubs line up
  final down = [for (final i in downIdx) tableOrder[i]];

  // The division below is ranked by a season seed: same seed, same trio.
  final pool = List<int>.from(poolIds);
  var s = seed & 0x7fffffff;
  int next() {
    s = (s * 1103515245 + 12345) & 0x7fffffff;
    return s;
  }

  for (var i = pool.length - 1; i > 0; i--) {
    final j = next() % (i + 1);
    final t = pool[i];
    pool[i] = pool[j];
    pool[j] = t;
  }
  final up = pool.take(upCount).toList();

  final clubs = List<int>.from(tableOrder);
  for (var i = 0; i < downIdx.length && i < up.length; i++) {
    clubs[downIdx[i]] = up[i];
  }
  // Keep the promoted clubs that had no slot (when the user's club was spared)
  // out of the list rather than growing it past twenty-one.
  return SeasonRollover(clubs: clubs, relegated: down, promoted: up);
}
