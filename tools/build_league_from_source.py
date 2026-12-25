#!/usr/bin/env python3
"""Rebuild assets/data/league.json from the 2026-27 source dataset.

The league is the 20 clubs the source dataset carries (verified against the
365scores Premier League table, tools/epl_26_27_clubs.json). Squads, positions,
ratings and photos come from the source; the club display names already used by
the app are kept. A player the source has no photo for is filled from the
365scores squad scraped into data/raw/squads/ when the same Arabic name is in
that club's squad.
"""
import json
import re
import sys

SRC = '/downloads/epl_2026_27_final_v4_photos-4e0a3279.json'
APP = 'assets/data/league.json'
OUT = 'assets/data/league.json'
RAW = 'data/raw/squads'
CLUBS = 'tools/epl_26_27_clubs.json'

GRP = {'GK': 'GK', 'DF': 'DEF', 'MF': 'MID', 'FW': 'FWD'}

src = json.load(open(SRC))
app = json.load(open(APP))
clubs_ref = json.load(open(CLUBS))['clubs']

# scraped squads, keyed by 365scores club id
scraped = {}
try:
    for c in clubs_ref:
        scraped[c['id365']] = json.load(open(f"{RAW}/{c['id365']}.json"))['players']
except FileNotFoundError:
    pass

old_names = {c['id']: c['ar'] for c in app['clubs']}
by_ar = {c['name_ar']: c for c in src['clubs']}
id365 = {}
for ref in clubs_ref:
    for c in src['clubs']:
        if c['name_ar'] == ref['ar'] or ref['ar'] in c['name_ar'] or c['name_ar'] in ref['ar']:
            id365[c['club_id']] = ref['id365']

filled = 0
clubs_out = []
for c in src['clubs']:
    cid = c['club_id']
    players = []
    photos = {}
    for p in scraped.get(id365.get(cid), []):
        photos.setdefault(p['name'].strip(), p.get('img'))
    for i, p in enumerate(c['players']):
        photo = p.get('photo_url') or ''
        if not photo.startswith('http'):
            alt = photos.get((p.get('name_ar') or '').strip())
            if alt and alt.startswith('http'):
                photo = alt
                filled += 1
        players.append({
            'id': f"{cid}_{i}",
            'ar': p.get('name_ar') or p.get('name_en'),
            'en': p.get('name_en') or '',
            'posAr': p.get('position_ar') or '',
            'pos': p.get('position') or '',
            'grp': GRP.get(p.get('position_group') or '', 'MID'),
            'age': p.get('age') or 0,
            'nat': p.get('nationality') or 'Egypt',
            'shirt': p.get('shirt_number') or 0,
            'value': int(p.get('market_value_eur') or 0),
            'rating': p.get('rating_final') or 0,
            'photo': photo,
        })
    ratings = [x['rating'] for x in players if x['rating']]
    clubs_out.append({
        'id': cid,
        'ar': old_names.get(cid) or c['name_ar'],
        'en': c.get('name_en') or '',
        'logo': f'assets/logos/logo_{cid}.png',
        'rating': round(sum(ratings) / len(ratings), 1) if ratings else 0,
        'players': players,
    })

clubs_out.sort(key=lambda c: -c['rating'])
out = {'season': src['meta'].get('season', '2026-2027'), 'clubs': clubs_out}
json.dump(out, open(OUT, 'w'), ensure_ascii=False, indent=1)
print(f"clubs {len(clubs_out)} players {sum(len(c['players']) for c in clubs_out)} "
      f"photos filled from 365scores {filled}")
