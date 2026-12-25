#!/usr/bin/env python3
"""Compare assets/data/league.json squads with the scraped 365scores squads."""
import json, re, sys

app = json.load(open('assets/data/league.json'))
ref = json.load(open('tools/epl_26_27_clubs.json'))['clubs']

def aid(url):
    m = re.search(r'Athletes/(\d+)', url or '')
    return m.group(1) if m else None

total_missing = total_extra = 0
for c in ref:
    try:
        sc = json.load(open(f"data/raw/squads/{c['id365']}.json"))['players']
    except FileNotFoundError:
        print(f"{c['ar']}: no scrape"); continue
    club = [x for x in app['clubs'] if x['id'] == c.get('club_id')]
    if not club:
        club = [x for x in app['clubs'] if x['ar'] == c['ar']]
    if not club:
        print(f"{c['ar']}: NOT IN APP"); continue
    club = club[0]
    ours = club['players']
    our_ids = {aid(p['photo']) for p in ours if aid(p['photo'])}
    our_names = {p['ar'].strip() for p in ours}
    missing = [p for p in sc if aid(p['img']) not in our_ids and p['name'].strip() not in our_names]
    ref_ids = {aid(p['img']) for p in sc if aid(p['img'])}
    ref_names = {p['name'].strip() for p in sc}
    extra = [p for p in ours if aid(p['photo']) not in ref_ids and p['ar'].strip() not in ref_names]
    total_missing += len(missing); total_extra += len(extra)
    print(f"{club['ar']:<20} app {len(ours):>3}  source {len(sc):>3}  missing {len(missing):>2}  extra {len(extra):>2}"
          + ("  " + ", ".join(p['name'] for p in missing[:4]) if missing else "")
          + ("  | extra: " + ", ".join(p['ar'] for p in extra[:4]) if extra else ""))
print(f"\nmissing from app: {total_missing}   not in source: {total_extra}")
