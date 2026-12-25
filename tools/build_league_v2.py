#!/usr/bin/env python3
"""Build league.json: 20 clubs of the 2026-27 Premier League.

Roster and ratings come from the source dataset (Transfermarkt squads and
market values). A player the 365scores squad has and the source dataset does
not is added with an estimated rating, marked ratingSource: "estimated".

Estimated rating = club average + the position and age offsets measured on the
source-rated players of this same dataset, clamped to [40, 96]:
  position  GK -5.0 | DEF +1.0 | MID +0.3 | FWD +0.6
  age       <21 -8.8 | 21-24 -3.2 | 25-28 +3.1 | 29-32 +4.5 | 33+ -2.4
"""
import json, re

SRC = '/downloads/epl_2026_27_final_v4_photos-4e0a3279.json'
APP = 'assets/data/league.json'
OUT = 'assets/data/league.json'
CLUBS = 'tools/epl_26_27_clubs.json'

POS_DEV = {'GK': -5.0, 'DEF': 1.0, 'MID': 0.3, 'FWD': 0.6}
AGE_DEV = [(-1, 20, -8.8), (21, 24, -3.2), (25, 28, 3.1), (29, 32, 4.5), (33, 99, -2.4)]
GRP = {'GK': 'GK', 'DF': 'DEF', 'MF': 'MID', 'FW': 'FWD'}
# Arabic names the source dataset leaves in English. Carried over from the
# earlier pipeline (tools_build_data.py), which took them from Arabic Wikipedia.
AR_NAMES = {
    'Ibrahim El Asyuti': 'إبراهيم الأسيوطي', 'Ahmed Abdelaziz': 'أحمد عبد العزيز',
    'Mohamed Emad': 'محمد عماد', 'Ahmed Kofta': 'أحمد كفتة',
    'Adam El Mallah': 'آدم الملاح', 'Mostafa Fawzy': 'مصطفى فوزي',
    'El Limby': 'الليمبي', 'Zaghloul El Zoughbi': 'زغلول الزغبي',
}
LINE = {'gk': 'GK', 'df': 'DEF', 'mf': 'MID', 'fw': 'FWD'}

src = json.load(open(SRC))
old = json.load(open(APP))
ref = json.load(open(CLUBS))['clubs']
old_names = {c['id']: c['ar'] for c in old['clubs']}
missing = json.load(open('/tmp/missing.json'))
ages = json.load(open('/tmp/ages.json'))


def aid(url):
    m = re.search(r'Athletes/(\d+)', url or '')
    return m.group(1) if m else None


def age_dev(age):
    for lo, hi, d in AGE_DEV:
        if lo <= (age or 0) <= hi:
            return d
    return 0.0


clubs_out = []
estimated = 0
for c in src['clubs']:
    cid = c['club_id']
    players = []
    for i, p in enumerate(c['players']):
        players.append({
            'id': f'{cid}_{i}',
            'ar': AR_NAMES.get(p.get('name_en')) or p.get('name_ar') or p.get('name_en'),
            'en': p.get('name_en') or '',
            'posAr': p.get('position_ar') or '',
            'pos': p.get('position') or '',
            'grp': GRP.get(p.get('position_group') or '', 'MID'),
            'age': p.get('age') or 0,
            'nat': p.get('nationality') or 'Egypt',
            'shirt': p.get('shirt_number') or 0,
            'value': int(p.get('market_value_eur') or 0),
            'rating': p.get('rating_final') or 0,
            'ratingSource': 'source',
            'photo': p.get('photo_url') or '',
        })
    rated = [x['rating'] for x in players if x['rating']]
    avg = sum(rated) / len(rated) if rated else 55.0
    for j, m in enumerate(x for x in missing if x['club_id'] == cid):
        info = ages.get(m['athlete']) or {}
        age = info.get('age') or 0
        grp = LINE.get(m['line'], 'MID')
        value = avg + POS_DEV[grp] + age_dev(age)
        players.append({
            'id': f'{cid}_x{j}',
            'ar': m['name'],
            'en': (m['name']),
            'posAr': m['pos'],
            'pos': m['pos'],
            'grp': grp,
            'age': age,
            'nat': m['nat'],
            'shirt': int(m['num']) if str(m['num']).isdigit() else 0,
            'value': 0,
            'rating': int(round(max(40, min(96, value)))),
            'ratingSource': 'estimated',
            'photo': f"https://imagecache.365scores.com/Athletes/{m['athlete']}.png",
        })
        estimated += 1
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
json.dump({'season': '2026/27', 'clubs': clubs_out}, open(OUT, 'w'),
          ensure_ascii=False, separators=(',', ':'))
print('clubs', len(clubs_out), 'players', sum(len(c['players']) for c in clubs_out),
      'estimated', estimated)
