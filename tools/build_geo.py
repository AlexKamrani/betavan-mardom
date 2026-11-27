"""Generate a relational SQLite database and a compact offline Flutter JSON catalog.
Run without arguments to fetch the national data; --preview creates a clearly marked local preview.
"""
import argparse, collections, json, pathlib, sqlite3, urllib.request
ROOT=pathlib.Path(__file__).resolve().parents[1]
BASE='https://raw.githubusercontent.com/sajaddp/list-of-cities-in-Iran/main/'
PROVINCES=['مرکزی','گیلان','مازندران','آذربایجان شرقی','آذربایجان غربی','کرمانشاه','خوزستان','فارس','کرمان','خراسان رضوی','اصفهان','سیستان و بلوچستان','کردستان','همدان','چهارمحال و بختیاری','لرستان','ایلام','کهگیلویه و بویراحمد','بوشهر','زنجان','سمنان','یزد','هرمزگان','تهران','اردبیل','قم','قزوین','گلستان','خراسان شمالی','خراسان جنوبی','البرز']
CAPITALS=['اراک','رشت','ساری','تبریز','ارومیه','کرمانشاه','اهواز','شیراز','کرمان','مشهد','اصفهان','زاهدان','سنندج','همدان','شهرکرد','خرم آباد','ایلام','یاسوج','بوشهر','زنجان','سمنان','یزد','بندرعباس','تهران','اردبیل','قم','قزوین','گرگان','بجنورد','بیرجند','کرج']
def fetch(path):
    req=urllib.request.Request(BASE+path,headers={'User-Agent':'BetavanGeoBuild/1.0'})
    with urllib.request.urlopen(req,timeout=60) as r:return r.read()
def dump(path,obj):path.write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':')),encoding='utf8')
def build(provinces,cities,neighborhoods,complete):
    assert len(provinces)==31 and len({x['id'] for x in provinces})==31
    assert len({x['id'] for x in cities})==len(cities)
    assert len(neighborhoods)==119 and len({x['id'] for x in neighborhoods})==119
    if complete: assert len(cities)>=1481, 'National city dataset incomplete'
    ids={x['id'] for x in provinces}; assert all(c['province_id'] in ids for c in cities); assert {c['province_id'] for c in cities}==ids
    tehran=next(c for c in cities if c['province_id']==123 and c['name']=='تهران')
    districts=[(str(tehran['id'])+'-'+str(i),tehran['id'],i) for i in range(1,23)]
    hoods=[(n['id'],str(tehran['id'])+'-'+n['district'].split()[-1],n['neighborhood']) for n in neighborhoods]
    out=ROOT/'data'/'iran_geo.sqlite'; tmp=out.with_suffix('.tmp'); tmp.unlink(missing_ok=True)
    with sqlite3.connect(tmp) as db:
        db.execute('PRAGMA foreign_keys=ON')
        db.executescript('''CREATE TABLE provinces(id INTEGER PRIMARY KEY,name TEXT NOT NULL UNIQUE);
CREATE TABLE cities(id INTEGER PRIMARY KEY,province_id INTEGER NOT NULL REFERENCES provinces(id),name TEXT NOT NULL,county_id INTEGER,district_id INTEGER);
CREATE INDEX city_province ON cities(province_id,name);
CREATE TABLE urban_regions(id TEXT PRIMARY KEY,city_id INTEGER NOT NULL REFERENCES cities(id),number INTEGER NOT NULL,UNIQUE(city_id,number));
CREATE TABLE neighborhoods(id INTEGER PRIMARY KEY,region_id TEXT NOT NULL REFERENCES urban_regions(id),name TEXT NOT NULL,UNIQUE(region_id,name));
CREATE TABLE metadata(key TEXT PRIMARY KEY,value TEXT NOT NULL);''')
        db.executemany('INSERT INTO provinces VALUES (?,?)',[(p['id'],p['name']) for p in provinces]);db.executemany('INSERT INTO cities VALUES (?,?,?,?,?)',[(c['id'],c['province_id'],c['name'],c.get('county_id'),c.get('district_id')) for c in cities]);db.executemany('INSERT INTO urban_regions VALUES (?,?,?)',districts);db.executemany('INSERT INTO neighborhoods VALUES (?,?,?)',hoods);db.executemany('INSERT INTO metadata VALUES (?,?)',[('complete',str(complete).lower()),('source',BASE),('source_year','1404' if complete else 'preview'),('neighborhood_source','user supplied workbook')]);assert db.execute('PRAGMA foreign_key_check').fetchall()==[];assert db.execute('PRAGMA integrity_check').fetchone()[0]=='ok'
    tmp.replace(out)
    catalog={}; cityids={}
    for p in sorted(provinces,key=lambda p:p['name']):
        cs=[c for c in cities if c['province_id']==p['id']];counts=collections.Counter(c['name'] for c in cs)
        labels={}
        for c in cs:
            label=c['name'] if counts[c['name']]==1 else f"{c['name']} (کد {c['id']})"
            labels[label]=str(c['id'])
        assert len(labels)==len(cs)
        catalog[p['name']]=sorted(labels);cityids[p['name']]=labels
    region_map={str(i):[] for i in range(1,23)}
    for n in neighborhoods:region_map[n['district'].split()[-1]].append(n['neighborhood'])
    dump(ROOT/'assets'/'geo'/'catalog.json',{'complete':complete,'cityCount':len(cities),'provinces':catalog,'cityIds':cityids,'tehranRegions':region_map})
    print(f'{len(provinces)} provinces, {len(cities)} cities, {len(districts)} Tehran regions, {len(hoods)} neighborhoods; full={complete}')
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('--preview',action='store_true');ap.add_argument('--source-dir',type=pathlib.Path);a=ap.parse_args()
    neighborhoods=json.loads((ROOT/'data'/'tehran_neighborhoods.json').read_text(encoding='utf8'))
    if a.preview:
        p=[{'id':i+100,'name':n} for i,n in enumerate(PROVINCES)];c=[{'id':(i+100)*10000000000+1,'province_id':i+100,'name':n} for i,n in enumerate(CAPITALS)]
    else:
        p,c=[json.loads((a.source_dir/f'{name}.json').read_bytes() if a.source_dir else fetch(f'dist/json/{name}.json')) for name in ('provinces','cities-filtered')]
    build(p,c,neighborhoods,not a.preview)
    if not a.preview and not a.source_dir:
        (ROOT/'data'/'UPSTREAM_LICENSE.txt').write_bytes(fetch('LICENSE'))
