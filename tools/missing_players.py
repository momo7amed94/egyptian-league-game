#!/usr/bin/env python3
"""List the players a club's 365scores squad has and our data does not."""
import json, re

def aid(url):
    m = re.search(r'Athletes/(\d+)', url or '')
    return m.group(1) if m else None

app = json.load(open('assets/data/league.json'))
ref = json.load(open('tools/epl_26_27_clubs.json'))['clubs']
out = []
for c in ref:
    sc = json.load(open(f"data/raw/squads/{c['id365']}.json"))['players']
    club = [x for x in app['clubs'] if x['id'] == c['club_id']][0]
    ids = {aid(p.get('photo')) for p in club['players'] if aid(p.get('photo'))}
    names = {p['ar'].strip() for p in club['players']}
    for p in sc:
        a = aid(p['img'])
        if a in ids or p['name'].strip() in names:
            continue
        out.append({'club_id': c['club_id'], 'club': club['ar'], 'id365': c['id365'],
                    'athlete': a, 'name': p['name'], 'pos': p['pos'], 'line': p['line'],
                    'num': p['num'], 'nat': p['nat'], 'img': p['img']})
json.dump(out, open('/tmp/missing.json', 'w'), ensure_ascii=False, indent=1)
print(len(out), 'missing players;', sum(1 for x in out if x['athlete']), 'with an athlete id')
