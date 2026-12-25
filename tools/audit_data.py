#!/usr/bin/env python3
"""Data audit for assets/data/league.json.

Prints one line per club and a global summary: clubs, players, photos,
goalkeepers per club, empty lines, duplicated players and non-Arabic names.
Exit code 1 when any check fails, so it can gate a build.
"""
import json
import re
import sys
from collections import Counter, defaultdict

PATH = sys.argv[1] if len(sys.argv) > 1 else 'assets/data/league.json'
MIN_GK = 2
MIN_SQUAD = 20
ARABIC = re.compile(r'[\u0600-\u06FF]')

data = json.load(open(PATH))
clubs = data['clubs']

def line(p):
    g = p.get('grp')
    if g == 'GK':
        return 'GK'
    if g in ('DF', 'DEF'):
        return 'DF'
    if g in ('MF', 'MID'):
        return 'MF'
    if g in ('FW', 'FWD'):
        return 'FW'
    pos = (p.get('pos') or '').lower()
    if 'keeper' in pos or 'حارس' in (p.get('posAr') or ''):
        return 'GK'
    if 'back' in pos or 'defend' in pos or 'دفاع' in (p.get('posAr') or ''):
        return 'DF'
    if 'midfield' in pos or 'وسط' in (p.get('posAr') or ''):
        return 'MF'
    if 'forward' in pos or 'attack' in pos or 'هجوم' in (p.get('posAr') or ''):
        return 'FW'
    return '??'

problems = []
print(f"{'club':<22}{'plr':>4}{'GK':>4}{'DF':>4}{'MF':>4}{'FW':>4}{'??':>4}{'img':>5}{'no':>4}{'bad':>5}")
totals = Counter()
by_name = defaultdict(list)
for c in clubs:
    ps = c['players']
    counts = Counter(line(p) for p in ps)
    with_photo = sum(1 for p in ps if (p.get('photo') or '').startswith('http'))
    bad_name = [p['ar'] for p in ps if not ARABIC.search(p.get('ar') or '')]
    for p in ps:
        by_name[(p.get('ar') or '').strip()].append(c['ar'])
    name = c['ar'][:21]
    print(f"{name:<22}{len(ps):>4}{counts['GK']:>4}{counts['DF']:>4}{counts['MF']:>4}"
          f"{counts['FW']:>4}{counts['??']:>4}{with_photo:>5}{len(ps)-with_photo:>4}{len(bad_name):>5}")
    totals['players'] += len(ps)
    totals['photo'] += with_photo
    totals['bad'] += len(bad_name)
    if counts['GK'] < MIN_GK:
        problems.append(f"{c['ar']}: {counts['GK']} goalkeepers (min {MIN_GK})")
    if len(ps) < MIN_SQUAD:
        problems.append(f"{c['ar']}: {len(ps)} players (min {MIN_SQUAD})")
    for k in ('DF', 'MF', 'FW'):
        if counts[k] == 0:
            problems.append(f"{c['ar']}: empty line {k}")
    if with_photo < len(ps):
        problems.append(f"{c['ar']}: {len(ps)-with_photo} players without a photo")
    if bad_name:
        problems.append(f"{c['ar']}: non-Arabic name {bad_name[0]}")

# A player listed in two clubs is a real duplicate only when it is the same
# athlete; two clubs can each field a different player with the same name.
import re as _re
def _aid(u):
    m = _re.search(r'Athletes/(\d+)', u or '')
    return m.group(1) if m else None
by_athlete = defaultdict(list)
for c in clubs:
    seen_here = defaultdict(int)
    for p in c['players']:
        a = _aid(p.get('photo'))
        if a:
            by_athlete[a].append(c['ar'])
        seen_here[p.get('ar', '').strip()] += 1
    for n, k in seen_here.items():
        if k > 1:
            # two different athletes can share a name; only the same athlete
            # twice in one squad is a real duplicate
            ids_here = {_aid(p.get('photo')) for p in c['players']
                        if p.get('ar', '').strip() == n and _aid(p.get('photo'))}
            if len(ids_here) < k:
                problems.append(f"{c['ar']}: the same name appears {k} times ({n})")
dups = {a: cs for a, cs in by_athlete.items() if len(set(cs)) > 1}
for a, cs in dups.items():
    problems.append(f"the same athlete is in two clubs: {' / '.join(sorted(set(cs)))}")
same_name = {n: cs for n, cs in by_name.items() if n and len(cs) > 1}
estimated = sum(1 for c in clubs for p in c['players'] if p.get('ratingSource') == 'estimated')

print()
print(f"clubs: {len(clubs)}")
print(f"players: {totals['players']}")
print(f"with photo: {totals['photo']}  without: {totals['players']-totals['photo']}")
print(f"non-Arabic names: {totals['bad']}")
print(f"duplicated players (same athlete): {len(dups)}")
print(f"same name in two clubs (different athletes): {len(same_name)}")
print(f"estimated ratings: {estimated}")
print()
if problems:
    print(f"{len(problems)} problems:")
    for p in problems:
        print(' -', p)
    sys.exit(1)
print('clean')
