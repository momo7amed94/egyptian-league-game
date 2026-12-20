import datetime as dt, json, os, subprocess, time, urllib.request, urllib.error
from pathlib import Path
project = 'demo-egypt-resolver'
base = f'http://127.0.0.1:18080/v1/projects/{project}/databases/(default)/documents'
path_root = f'projects/{project}/databases/(default)/documents/'
root = 'leagues/acceptance'
fixture = '6_1_2'
match = f'{root}/matches/{fixture}'
marker = f'{root}/resolved_rounds/6'

def http(url, method='GET', body=None, token=None):
    h={'Content-Type':'application/json'}
    if token: h['Authorization']='Bearer '+token
    req=urllib.request.Request(url, data=None if body is None else json.dumps(body).encode(), headers=h, method=method)
    try:
        with urllib.request.urlopen(req, timeout=10) as r: return r.status,json.load(r)
    except urllib.error.HTTPError as e: return e.code,json.load(e)

def account(email):
    status, data=http('http://127.0.0.1:19099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator', 'POST', {'email':email,'password':'emulator-test-only','returnSecureToken':True})
    assert status==200, status
    return data['localId'],data['idToken']

def put(path, fields):
    status,_=http(f'{base}/{path}', 'PATCH', {'fields':fields}, 'owner')
    assert status==200, (path,status)

def val(x): return {'integerValue':str(x)} if type(x) is int else {'stringValue':x}

expected=json.loads(Path('engine/test_vectors/round_6.expected.json').read_text())['results'][0]
vector=json.loads(Path('engine/test_vectors/round_6.json').read_text())
for h in range(3,21,2):
    vector['fixtures'].append({'round':6,'home_id':h,'away_id':h+1})
    for id,template in zip([h,h+1],vector['clubs'][:2]):
        club=json.loads(json.dumps(template))
        club.update(club_id=id,human=False)
        for p in club['squad']+club['bench']: p['id']=f'{id}/{p["id"]}'
        vector['clubs'].append(club)
fixture_ids=[f'{f["round"]}_{f["home_id"]}_{f["away_id"]}' for f in vector['fixtures']]

def manifest(offset):
    then=dt.datetime.now(dt.timezone.utc)+dt.timedelta(seconds=offset)
    put(f'{root}/resolver/current', {'round':val(6),'round_id':val('6'),
        'kickoff_at':{'timestampValue':then.isoformat().replace('+00:00','Z')},
        'fixture_ids':{'arrayValue':{'values':[val(id) for id in fixture_ids]}}, 'input_json':val(json.dumps(vector)),
        'manager_uid_by_club':{'mapValue':{'fields':{'1':val(home_id),'2':val(away_id)}}}})

def write(path, data):
    return {'update':{'name':path_root+path,'fields':{k:val(v) for k,v in data.items()}},
       'currentDocument':{'exists':False},
       'updateTransforms':[{'fieldPath':'resolved_at','setToServerValue':'REQUEST_TIME'}]}

bot_id,bot=account('resolver@example.test')
home_id,home=account('home@example.test')
away_id,away=account('away@example.test')
put('resolver_config/access', {'bot_uid':val(bot_id)})
manifest(12)
score={'round':6,'home_id':1,'away_id':2,'home_goals':expected['home_goals'],'away_goals':expected['away_goals'],'report_json':'{}'}
commit={'writes':[write(match,score),write(marker,{'round':6,'fixture_count':1})]}
assert http(base+':commit','POST',commit,bot)[0]==403
print('Before kickoff: resolver write denied')
players = json.loads(Path('engine/test_vectors/round_6.json').read_text())['clubs']
def submit(index, uid, token):
    c=players[index]
    for p in c['squad']: p['id']='saved-'+p['id'] if not p['id'].startswith('saved-') else p['id']
    w=write(f'{root}/lineup_rounds/6/clubs/{index+1}',{'uid':uid,'round':6,'lineup_json':json.dumps(c)})
    w['updateTransforms'][0]['fieldPath']='saved_at'
    w.pop('currentDocument')
    return http(base+':commit','POST',{'writes':[w]},token)[0]
assert submit(0,home_id,away)==403
assert submit(0,home_id,home)==200
assert submit(1,away_id,away)==200
print('Two managers saved separate elevens; other manager cannot replace either')
time.sleep(12)
assert http(base+'/'+root+'/resolver/current',token=home)[0]==403
assert submit(0,home_id,home)==403
print('A manager cannot change the eleven after kickoff')
assert http(base+':commit','POST',commit,home)[0]==403
assert http(base+':commit','POST',commit,away)[0]==403
print('Normal managers cannot read frozen inputs or write scores')
assert http(base+':commit','POST',{'writes':[write(root+'/matches/6_21_22',score)]},bot)[0]==403
print('Bot cannot write an unstaged fixture')
env = {**os.environ,'FIREBASE_API_KEY':'emulator','FIREBASE_PROJECT_ID':project,
       'BOT_EMAIL':'resolver@example.test','BOT_PASSWORD':'emulator-test-only','SEASON_ID':'acceptance'}
def run_job(*args, expects):
    cmd=['dart','run','bin/pending_round.dart',*args]
    r=subprocess.run(cmd,cwd='engine',env=env,text=True,capture_output=True,timeout=90)
    assert r.returncode == 0,(r.returncode,r.stderr)
    assert expects in r.stdout,r.stdout
    print(r.stdout.strip())
run_job('--check', expects='Round 6 due')
run_job('--resolve', expects='Round 6 committed atomically: 10 fixtures')
run_job('--resolve', expects='Round 6 already resolved')
status,_=http(base+':commit','POST',commit,bot)
assert status in {400,403,409},status
assert http(base+'/'+match,'DELETE',token=bot)[0]==403
first=http(base+'/'+match,token=home)
second=http(base+'/'+match,token=away)
assert first[0]==second[0]==200
assert first[1]['fields']==second[1]['fields']
assert first[1]['fields']['home_goals']==val(expected['home_goals'])
assert first[1]['fields']['away_goals']==val(expected['away_goals'])
assert http(base+'/'+marker,token=home)[1]['fields']['fixture_count']==val(10)
assert all(http(base+'/'+root+'/matches/'+f,token=away)[0]==200 for f in fixture_ids)
print('All 10 fixtures in a 21-club round (one bye) are readable; completion count is 10')
ratings=json.loads(first[1]['fields']['report_json']['stringValue'])['ratings']
assert len(ratings)==22 and all(p.startswith('saved-') for p in ratings)
print('Repeat and delete refused; two Firebase identities read the same score from their saved elevens')



# Cup days. A two-leg tie is decided only by the second leg, and the deciding
# day must commit the match, the award receipt and the marker together.
def stage(round_no, fixtures, uid_map, input_doc, seconds=6):
    then=dt.datetime.now(dt.timezone.utc)+dt.timedelta(seconds=seconds)
    put(f'{root}/resolver/current', {'round':val(round_no),'round_id':val(str(round_no)),
        'kickoff_at':{'timestampValue':then.isoformat().replace('+00:00','Z')},
        'fixture_ids':{'arrayValue':{'values':[val(f'{round_no}_{h}_{a}') for h,a in fixtures]}},
        'input_json':val(json.dumps(input_doc)),
        'manager_uid_by_club':{'mapValue':{'fields':{str(k):val(v) for k,v in uid_map.items()}}}})

def save_eleven(round_no, club_id, uid, token):
    base_club=json.loads(json.dumps(players[0]))
    base_club.update(club_id=club_id,human=True)
    for p in base_club['squad']+base_club['bench']: p['id']=f'{club_id}/{p["id"]}'
    w=write(f'{root}/lineup_rounds/{round_no}/clubs/{club_id}',
        {'uid':uid,'round':round_no,'lineup_json':json.dumps(base_club)})
    w['updateTransforms'][0]['fieldPath']='saved_at'
    w.pop('currentDocument')
    status,body=http(base+':commit','POST',{'writes':[w]},token)
    assert status==200,(status,body)

HUMANS=(1,2)
def cup_input(round_no, fixtures, stage_no, byes, seed=926, sponsor=None):
    doc={'round':round_no,'referee':2,'fixtures':[],'clubs':[]}
    for h,a in fixtures:
        doc['fixtures'].append({'round':round_no,'home_id':h,'away_id':a})
        for cid in (h,a):
            c=json.loads(json.dumps(players[0]))
            c.update(club_id=cid,human=cid in HUMANS)
            for p in c['squad']+c['bench']: p['id']=f'{cid}/{p["id"]}'
            doc['clubs'].append(c)
    if stage_no is not None:
        doc['cup_decider']={'stage':stage_no,'season_seed':seed,'opening_byes':byes}
        if sponsor: doc['cup_decider']['sponsor_by_club']=sponsor
    return doc

# First leg at 35: club 1 at home to club 2, both elevens saved separately.
legs=[(1,2),(3,4),(5,6),(7,8),(9,10)]
stage(35,legs,{1:home_id,2:away_id},cup_input(35,legs,None,[]))
save_eleven(35,1,home_id,home)
save_eleven(35,2,away_id,away)
time.sleep(6)
run_job('--resolve', expects='Round 35 committed atomically: 5 fixtures')
leg1=http(base+f'/{root}/matches/35_1_2',token=home)
assert leg1[0]==200
assert http(base+f'/{root}/cup_settlements/35',token=home)[0]==404, 'no settlement before the deciding leg'
print('First leg played and readable; nothing decided or paid yet')

# Deciding leg at 36, club 2 at home. Nineteen other clubs had byes.
byes=[c for c in range(11,22)]
deciders=[(a,h) for h,a in legs]
stage(36,deciders,{2:away_id,1:home_id},cup_input(36,deciders,0,byes))
save_eleven(36,2,away_id,away)
save_eleven(36,1,home_id,home)
time.sleep(6)
run_job('--resolve', expects='Round 36 committed atomically: 5 fixtures')
r36=http(base+f'/{root}/cup_settlements/36',token=home)
assert r36[0]==200, r36
receipt=json.loads(r36[1]['fields']['settlement_json']['stringValue'])
g1=[leg1[1]['fields']['home_goals']['integerValue'],leg1[1]['fields']['away_goals']['integerValue']]
leg2=http(base+f'/{root}/matches/36_2_1',token=away)
assert leg2[0]==200
g2=[leg2[1]['fields']['home_goals']['integerValue'],leg2[1]['fields']['away_goals']['integerValue']]
agg={1:int(g1[0])+int(g2[1]), 2:int(g1[1])+int(g2[0])}
assert receipt['ties'][0]['home_id']==1 and receipt['ties'][0]['away_id']==2
assert receipt['ties'][0]['home_aggregate']==agg[1] and receipt['ties'][0]['away_aggregate']==agg[2]
winner=max(agg,key=lambda k:(agg[k],-k))
assert receipt['ties'][0]['winner_id']==winner
assert receipt['award_by_club'][str(winner)]==250000
assert len(receipt['next_pairs'])==8, 'five winners plus eleven byes make eight ties'
assert len(receipt['ties'])==5
assert sum(receipt['award_by_club'].values())==5*250000
print('Second leg decided the tie on aggregate; the receipt names the winner and pays the advance award once')

# The final: a single neutral match with the trophy and both half sponsorships.
final_input=cup_input(43,[(1,2)],4,[],sponsor={'1':200000,'2':400000})
stage(43,[(1,2)],{1:home_id,2:away_id},final_input)
save_eleven(43,1,home_id,home)
save_eleven(43,2,away_id,away)
time.sleep(6)
run_job('--resolve', expects='Round 43 committed atomically: 1 fixtures')
final_receipt=http(base+f'/{root}/cup_settlements/43',token=home)
second_receipt=http(base+f'/{root}/cup_settlements/43',token=away)
assert final_receipt[0]==second_receipt[0]==200
assert final_receipt[1]['fields']==second_receipt[1]['fields']
final=json.loads(final_receipt[1]['fields']['settlement_json']['stringValue'])
assert final['champion_id'] in [1,2]
assert sum(final['award_by_club'].values())==5300000
assert final['award_by_club'][str(final['champion_id'])]>5000000
m43=http(base+f'/{root}/matches/43_1_2',token=home)
done=http(base+f'/{root}/resolved_rounds/43',token=home)
assert m43[0]==done[0]==200
assert m43[1]['fields']['resolved_at']==final_receipt[1]['fields']['resolved_at']==done[1]['fields']['resolved_at']
run_job('--resolve', expects='Round 43 already resolved')
assert http(base+f'/{root}/cup_settlements/43',token=home)==final_receipt
print('Final: one neutral match, both readers agree on the champion and the money, match and receipt share one commit, retry paid nothing again')



# A real buyer: another manager's club pays, the seller is credited, the player
# moves, and the whole thing is committed once.
def commit(writes, token):
    return http(base+':commit','POST',{'writes':writes},token)

def write_doc(path, fields, mask=None, exists=None):
    w={'update':{'name':path_root+path,'fields':fields}}
    if mask: w['updateMask']={'fieldPaths':mask}
    if exists is not None: w['currentDocument']={'exists':exists}
    return w

sv=lambda v:{'stringValue':v}
iv=lambda v:{'integerValue':str(v)}
bv=lambda v:{'booleanValue':v}
av=lambda vs:{'arrayValue':{'values':[sv(x) for x in vs]}}

# Two clubs with money and squads; the seller lists, the buyer asks.
club_writes=[
  write_doc(f'{root}/clubs/1',{'budget':iv(2000000),'player_ids':av(['p1','p2','p3']+[f'x{i}' for i in range(4,15)])},exists=False),
  write_doc(f'{root}/clubs/2',{'budget':iv(5000000),'player_ids':av(['q1','q2'])},exists=False),
]
st,body=commit(club_writes,bot)
assert st==200,(st,body)
st,body=commit([write_doc(f'{root}/managers/{home_id}',{'club_id':iv(1)},exists=False)],home)
assert st==200,(st,body)
st,body=commit([write_doc(f'{root}/managers/{away_id}',{'club_id':iv(2)},exists=False)],away)
assert st==200,(st,body)
st,_=commit([write_doc(f'{root}/managers/{away_id}',{'club_id':iv(1)},exists=False)],home)
assert st==403,'a manager cannot claim another account club'
# The app keeps its own club document current (same fields as
# GameRepository.clubPayload, covered by test/transfer_docs_test.dart).
st,body=commit([write_doc(f'{root}/clubs/1',{'budget':iv(2000000),'player_ids':av(['p1','p2','p3']+[f'x{i}' for i in range(4,15)])},mask=['budget','player_ids'])],home)
assert st==200,('own club update',st,body)
st,_=commit([write_doc(f'{root}/clubs/2',{'budget':iv(1)},mask=['budget'])],home)
assert st==403,'a manager cannot move another club money'
st,_=commit([write_doc(f'{root}/listings/p1',{'seller_club_id':iv(2),'ask_price':iv(1000000),
    'listed_round':iv(42),'sold':bv(False)},exists=False)],home)
assert st==403,'a manager cannot list a player for a club that is not his'
st,body=commit([write_doc(f'{root}/listings/p1',{'seller_club_id':iv(1),'ask_price':iv(1000000),
    'listed_round':iv(42),'sold':bv(False)},exists=False)],home)
assert st==200,(st,body)
st,body=commit([write_doc(f'{root}/purchase_intents/p1',{'player_id':sv('p1'),'buyer_club_id':iv(2),
    'buyer_uid':sv(away_id),'price':iv(1000000),'status':sv('open')},exists=False)],away)
assert st==200,(st,body)
st,_=commit([write_doc(f'{root}/transfers/p1',{'player_id':sv('p1'),'price':iv(1)})],home)
assert st==403,'a manager cannot write a settlement himself'
run_job('--transfers', expects='Transfers: 1 settled, 0 refused')
buyer=http(base+f'/{root}/clubs/2',token=away)
seller=http(base+f'/{root}/clubs/1',token=home)
assert buyer[1]['fields']['budget']==iv(4000000)
assert seller[1]['fields']['budget']==iv(2900000)
assert [v['stringValue'] for v in buyer[1]['fields']['player_ids']['arrayValue']['values']]==['q1','q2','p1']
seller_ids=[v['stringValue'] for v in seller[1]['fields']['player_ids']['arrayValue']['values']]
assert len(seller_ids)==13 and 'p1' not in seller_ids and 'p2' in seller_ids
assert http(base+f'/{root}/listings/p1',token=home)[1]['fields']['sold']==bv(True)
assert http(base+f'/{root}/transfers/p1',token=away)[1]['fields']['seller_proceeds']==iv(900000)
assert http(base+f'/{root}/purchase_intents/p1',token=home)[1]['fields']['status']==sv('settled')
run_job('--transfers', expects='Transfers: 0 settled, 0 refused, 0 expired')
assert http(base+f'/{root}/clubs/2',token=away)[1]['fields']['budget']==iv(4000000),'paid twice'
print('A real buyer: the money moved once, the player moved club, and nobody could fake a sale')

# A buyer with no money is refused, and told why.
st,body=commit([write_doc(f'{root}/clubs/3',{'budget':iv(500000),'player_ids':av(['r1','r2'])},exists=False)],bot)
assert st==200,(st,body)
st,body=commit([write_doc(f'{root}/managers/{bot_id}',{'club_id':iv(3)},exists=False)],bot)
assert st==200,(st,body)
st,body=commit([write_doc(f'{root}/listings/p2',{'seller_club_id':iv(1),'ask_price':iv(1000000),
    'listed_round':iv(42),'sold':bv(False)},exists=False)],home)
assert st==200,(st,body)
st,body=commit([write_doc(f'{root}/purchase_intents/p2',{'player_id':sv('p2'),'buyer_club_id':iv(3),
    'buyer_uid':sv(bot_id),'price':iv(1000000),'status':sv('open')},exists=False)],bot)
assert st==200,(st,body)
run_job('--transfers', expects='Transfers: 0 settled, 1 refused, 0 expired')
refused=http(base+f'/{root}/purchase_intents/p2',token=home)[1]['fields']
assert refused['status']==sv('refused') and refused['reason']==sv('noFunds')
assert http(base+f'/{root}/listings/p2',token=home)[1]['fields']['sold']==bv(False)
assert http(base+f'/{root}/clubs/1',token=home)[1]['fields']['budget']==iv(2900000)
print('A buyer without the money is refused by name, and nothing moves')



# A listing nobody bought goes back to his club after three rounds.
st,body=commit([write_doc(f'{root}/listings/p9',{'seller_club_id':iv(1),'ask_price':iv(500000),
    'listed_round':iv(38),'sold':bv(False)},exists=False)],home)
assert st==200,(st,body)
run_job('--transfers', expects='Transfers: 0 settled, 0 refused, 1 expired')
assert http(base+f'/{root}/listings/p9',token=home)[0]==404,'the old listing is gone'
assert http(base+f'/{root}/listings/p2',token=home)[0]==200,'the fresh one stays'
print('A listing has three rounds on the server, then it leaves; a fresh one stays')
