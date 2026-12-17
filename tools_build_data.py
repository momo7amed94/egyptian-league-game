import json,os
ROOT=os.path.dirname(os.path.abspath(__file__))
SRC='/downloads/epl_2026_27_final_v4_photos-4e0a3279.json'
AR_NAMES={"Ibrahim El Asyuti": "إبراهيم الأسيوطي", "Ahmed Abdelaziz": "أحمد عبد العزيز", "Mohamed Emad": "محمد عماد", "Ahmed Kofta": "أحمد كفتة", "Adam El Mallah": "آدم الملاح", "Mostafa Fawzy": "مصطفى فوزي", "El Limby": "الليمبي", "Zaghloul El Zoughbi": "زغلول الزغبي"}
d=json.load(open(SRC))
clubs=[]
have=0; miss=0
for c in d['clubs']:
    players=[]
    for i,p in enumerate(c['players']):
        pid=f"{c['club_id']}_{i}"
        rel=p.get('photo_url') if p.get('photo_status')=='found' else None
        if rel: have+=1
        else: miss+=1
        players.append({
          'id':pid,
          'ar':AR_NAMES.get(p.get('name_en')) or p.get('name_ar') or p.get('name_en'),
          'en':p.get('name_en'),
          'posAr':p.get('position_ar'),
          'pos':p.get('position'),
          'grp':p.get('position_group'),
          'dob':p.get('date_of_birth'),
          'age':p.get('age'),
          'nat':p.get('nationality'),
          'shirt':p.get('shirt_number'),
          'value':p.get('market_value_eur'),
          'rating':p.get('rating_final'),
          'photo':rel,
          'apps':(p.get('season_2026_27') or {}).get('appearances'),
          'goals':(p.get('season_2026_27') or {}).get('goals'),
          'assists':(p.get('season_2026_27') or {}).get('assists'),
        })
    rs=[x['rating'] for x in players if isinstance(x['rating'],(int,float))]
    logo=f"assets/logos/logo_{c['club_id']}.png"
    clubs.append({'id':c['club_id'],'ar':c['name_ar'],'en':c['name_en'],
      'logo':logo if os.path.exists(os.path.join(ROOT,logo)) else None,
      'rating':round(sum(rs)/len(rs),1) if rs else None,
      'players':players})
out={'season':'2026/27','clubs':clubs}
json.dump(out,open(os.path.join(ROOT,'assets/data/league.json'),'w'),ensure_ascii=False,separators=(',',':'))
print('players with photo',have,'missing',miss,'size',os.path.getsize(os.path.join(ROOT,'assets/data/league.json')))
