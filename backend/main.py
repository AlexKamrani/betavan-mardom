import os, sqlite3, secrets, hashlib, hmac, time, re, json
from contextlib import contextmanager
from fastapi import FastAPI, HTTPException, Depends, Header
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

app=FastAPI(title='Be Tavane Mardom shared pilot API')
app.add_middleware(CORSMiddleware,allow_origins=['*'],allow_methods=['GET','POST','PATCH'],allow_headers=['Authorization','Content-Type'])
@contextmanager
def db():
    c=sqlite3.connect(os.environ.get('BETAVAN_DB','betavan.sqlite'),timeout=10)
    c.row_factory=sqlite3.Row
    c.execute('PRAGMA foreign_keys=ON')
    try:
        c.executescript('''CREATE TABLE IF NOT EXISTS accounts(id INTEGER PRIMARY KEY, username TEXT UNIQUE NOT NULL, password TEXT NOT NULL, name TEXT NOT NULL, role TEXT NOT NULL, gender TEXT NOT NULL, province TEXT NOT NULL, city TEXT NOT NULL, region TEXT NOT NULL, hood TEXT NOT NULL, subject TEXT NOT NULL, grade TEXT NOT NULL, mode TEXT NOT NULL, hours INTEGER NOT NULL DEFAULT 12);
        CREATE TABLE IF NOT EXISTS teacher_settings(account_id INTEGER PRIMARY KEY REFERENCES accounts(id), subjects TEXT NOT NULL, capacity INTEGER NOT NULL DEFAULT 10);
        CREATE TABLE IF NOT EXISTS sessions(token TEXT PRIMARY KEY, account_id INTEGER REFERENCES accounts(id), expires INTEGER NOT NULL);
        CREATE TABLE IF NOT EXISTS requests(id INTEGER PRIMARY KEY, student_id INTEGER NOT NULL REFERENCES accounts(id), teacher_id INTEGER NOT NULL REFERENCES accounts(id), subject TEXT NOT NULL, grade TEXT NOT NULL, mode TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'pending', reason TEXT NOT NULL DEFAULT '', created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
        CREATE UNIQUE INDEX IF NOT EXISTS active_request ON requests(student_id,teacher_id,subject,grade) WHERE status IN ('pending','accepted');''')
        yield c
        c.commit()
    finally:c.close()

def hashed(p,salt=None):
    salt=salt or secrets.token_hex(16)
    return salt+':'+hashlib.scrypt(p.encode(),salt=bytes.fromhex(salt),n=16384,r=8,p=1).hex()
def public(row):return {k:row[k] for k in ('id','name','role','gender','province','city','region','hood','subject','grade','mode','hours')}
def tokenhash(s):return hashlib.sha256(s.encode()).hexdigest()
def session(c,u):
    t=secrets.token_urlsafe(32);c.execute('INSERT INTO sessions VALUES (?,?,?)',(tokenhash(t),u['id'],int(time.time())+86400*7));return {'token':t,'user':public(u)}
def me(authorization:str=Header(default='')):
    if not authorization.startswith('Bearer '):raise HTTPException(401,'Authentication required')
    with db() as c:
        u=c.execute('SELECT a.* FROM accounts a JOIN sessions s ON a.id=s.account_id WHERE s.token=? AND s.expires>?',(tokenhash(authorization[7:]),int(time.time()))).fetchone()
        if not u:raise HTTPException(401,'Session expired')
        return public(u)
class Login(BaseModel):
    username:str=Field(min_length=3,max_length=40); password:str=Field(min_length=8,max_length=128)
class Register(Login):
    invite:str=Field(max_length=128);name:str=Field(min_length=1,max_length=50);role:str;gender:str;province:str=Field(max_length=80);city:str=Field(max_length=100);region:str=Field(max_length=50);hood:str=Field(max_length=100);subject:str;grade:str;mode:str
class TeachingProfile(BaseModel):
    subjects:list[str]=Field(min_length=1,max_length=20)
    hours:int=Field(ge=0,le=100)
    capacity:int=Field(ge=0,le=100)
    grade:str
    mode:str
class Profile(BaseModel):
    province:str=Field(max_length=80);city:str=Field(max_length=100);region:str=Field(max_length=50);hood:str=Field(max_length=100);gender:str;hours:int=Field(ge=0,le=100)
class Request(BaseModel):
    teacher_id:int;subject:str;grade:str;mode:str
class Update(BaseModel):
    status:str;reason:str=Field(default='',max_length=160)
SUBJECTS={'ریاضی','علوم','انگلیسی','فارسی','عربی','فیزیک','شیمی','زیست شناسی','مطالعات اجتماعی','کامپیوتر','دینی','جغرافیا','تاریخ'};GRADES={'اول','دوم','سوم','چهارم','پنجم','ششم','هفتم','هشتم','نهم','دهم','یازدهم','دوازدهم'};MODES={'حضوری','آنلاین','هر دو'}
@app.get('/health')
def health():return {'ok':True}
@app.post('/register')
def register(x:Register):
    invite=os.environ.get('BETAVAN_INVITE','')
    if not invite or not hmac.compare_digest(x.invite,invite):raise HTTPException(403,'Invalid pilot invitation')
    if not re.fullmatch(r'[a-zA-Z0-9_.-]{3,40}',x.username) or x.role not in ('student','teacher') or x.gender not in ('female','male') or x.subject not in SUBJECTS or x.grade not in GRADES or x.mode not in MODES:raise HTTPException(422,'Invalid registration fields')
    with db() as c:
        try:
            cur=c.execute('INSERT INTO accounts(username,password,name,role,gender,province,city,region,hood,subject,grade,mode) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',(x.username.lower(),hashed(x.password),x.name,x.role,x.gender,x.province,x.city,x.region,x.hood,x.subject,x.grade,x.mode))
        except sqlite3.IntegrityError:raise HTTPException(409,'Username already exists')
        return session(c,c.execute('SELECT * FROM accounts WHERE id=?',(cur.lastrowid,)).fetchone())
@app.post('/login')
def login(x:Login):
    with db() as c:
        u=c.execute('SELECT * FROM accounts WHERE username=?',(x.username.lower(),)).fetchone()
        if not u or not hmac.compare_digest(hashed(x.password,u['password'].split(':')[0]),u['password']):raise HTTPException(401,'Invalid username or password')
        return session(c,u)
@app.post('/logout')
def logout(authorization:str=Header(default=''),u=Depends(me)):
    with db() as c:c.execute('DELETE FROM sessions WHERE token=?',(tokenhash(authorization[7:]),))
    return {'ok':True}
@app.patch('/profile')
def profile(x:Profile,u=Depends(me)):
    if x.gender not in ('female','male'):raise HTTPException(422,'Invalid gender')
    with db() as c:
        c.execute('UPDATE accounts SET province=?,city=?,region=?,hood=?,gender=?,hours=? WHERE id=?',(x.province,x.city,x.region,x.hood,x.gender,x.hours,u['id']))
        return public(c.execute('SELECT * FROM accounts WHERE id=?',(u['id'],)).fetchone())
def teaching(c,t):
    settings=c.execute('SELECT * FROM teacher_settings WHERE account_id=?',(t['id'],)).fetchone()
    subjects=json.loads(settings['subjects']) if settings else [t['subject']]
    capacity=settings['capacity'] if settings else 10
    active=c.execute("SELECT COUNT(DISTINCT student_id), COUNT(*) FROM requests WHERE teacher_id=? AND status='accepted'",(t['id'],)).fetchone()
    completed=c.execute("SELECT COUNT(*) FROM requests WHERE teacher_id=? AND status='completed' AND strftime('%Y-%m',updated)=strftime('%Y-%m','now')",(t['id'],)).fetchone()[0]
    return dict(subjects=subjects, hours=t['hours'], capacity=capacity,grade=t['grade'],mode=t['mode'],active_students=active[0],reserved_hours=active[1],completed_hours=completed,remaining_hours=max(0,t['hours']-active[1]-completed),remaining_capacity=max(0,capacity-active[0]))
def available(c,t,student_id):
    p=teaching(c,t)
    existing=c.execute("SELECT 1 FROM requests WHERE teacher_id=? AND student_id=? AND status='accepted'",(t['id'],student_id)).fetchone()
    return p['remaining_hours']>0 and p['capacity']>0 and (p['remaining_capacity']>0 or existing is not None)
@app.get('/teaching-profile')
def get_teaching(u=Depends(me)):
    if u['role']!='teacher':raise HTTPException(403,'Teachers only')
    with db() as c:return teaching(c,c.execute('SELECT * FROM accounts WHERE id=?',(u['id'],)).fetchone())
@app.patch('/teaching-profile')
def set_teaching(x:TeachingProfile,u=Depends(me)):
    if u['role']!='teacher':raise HTTPException(403,'Teachers only')
    if not set(x.subjects)<=SUBJECTS or x.grade not in GRADES or x.mode not in MODES:raise HTTPException(422,'Invalid teaching fields')
    subjects=list(dict.fromkeys(x.subjects))
    with db() as c:
        c.execute('BEGIN IMMEDIATE')
        c.execute('UPDATE accounts SET subject=?,grade=?,mode=?,hours=? WHERE id=?',(subjects[0],x.grade,x.mode,x.hours,u['id']))
        c.execute('INSERT INTO teacher_settings(account_id,subjects,capacity) VALUES (?,?,?) ON CONFLICT(account_id) DO UPDATE SET subjects=excluded.subjects,capacity=excluded.capacity',(u['id'],json.dumps(subjects,ensure_ascii=False),x.capacity))
        return teaching(c,c.execute('SELECT * FROM accounts WHERE id=?',(u['id'],)).fetchone())
@app.get('/teachers')
def teachers(subject:str,grade:str,mode:str,u=Depends(me)):
    if u['role']!='student':raise HTTPException(403,'Students only')
    with db() as c:
        rows=c.execute("SELECT * FROM accounts WHERE role='teacher' AND grade=? AND hours>0",(grade,)).fetchall()
        return [dict(id=r['id'],name=r['name'],subject=subject,grade=r['grade'],mode=('آنلاین' if r['mode']=='هر دو' and (r['province'],r['city'])!=(u['province'],u['city']) else r['mode'])) for r in rows if subject in teaching(c,r)['subjects'] and available(c,r,u['id']) and ((mode in ('آنلاین','هر دو') and r['mode'] in ('آنلاین','هر دو')) or (mode in ('حضوری','هر دو') and r['mode'] in ('حضوری','هر دو') and (r['province'],r['city'])==(u['province'],u['city'])))]
@app.post('/requests')
def create(x:Request,u=Depends(me)):
    if u['role']!='student':raise HTTPException(403,'Students only')
    with db() as c:
        c.execute('BEGIN IMMEDIATE')
        t=c.execute("SELECT * FROM accounts WHERE id=? AND role='teacher'",(x.teacher_id,)).fetchone()
        if not t or x.subject not in teaching(c,t)['subjects'] or t['grade']!=x.grade or not available(c,t,u['id']) or x.mode not in ('حضوری','آنلاین') or t['mode'] not in (x.mode,'هر دو') or (x.mode=='حضوری' and (t['province'],t['city'])!=(u['province'],u['city'])):raise HTTPException(422,'Teacher unavailable')
        try:cur=c.execute('INSERT INTO requests(student_id,teacher_id,subject,grade,mode) VALUES (?,?,?,?,?)',(u['id'],x.teacher_id,x.subject,x.grade,x.mode))
        except sqlite3.IntegrityError:raise HTTPException(409,'Active request already exists')
        return {'id':cur.lastrowid}
@app.get('/requests')
def requests(u=Depends(me)):
    key='teacher_id' if u['role']=='teacher' else 'student_id'
    with db() as c:
        return [dict(r) for r in c.execute(f'SELECT r.*,s.name AS student_name,t.name AS teacher_name FROM requests r JOIN accounts s ON s.id=r.student_id JOIN accounts t ON t.id=r.teacher_id WHERE r.{key}=? ORDER BY r.id DESC',(u['id'],))]
@app.patch('/requests/{rid}')
def update(rid:int,x:Update,u=Depends(me)):
    with db() as c:
        c.execute('BEGIN IMMEDIATE')
        key='teacher_id' if u['role']=='teacher' else 'student_id';r=c.execute(f'SELECT * FROM requests WHERE id=? AND {key}=?',(rid,u['id'])).fetchone()
        if not r:raise HTTPException(404,'Request not found')
        allowed={('pending','accepted'),('pending','rejected'),('accepted','completed')} if u['role']=='teacher' else {('pending','cancelled')}
        if (r['status'],x.status) not in allowed:raise HTTPException(409,'Invalid status transition')
        if x.status=='accepted':
            t=c.execute('SELECT * FROM accounts WHERE id=?',(u['id'],)).fetchone()
            p=teaching(c,t)
            if not available(c,t,r['student_id']) or r['subject'] not in p['subjects'] or r['grade']!=p['grade'] or (r['mode']!=p['mode'] and p['mode']!='هر دو'):raise HTTPException(409,'Teacher capacity or teaching settings changed')
        cur=c.execute('UPDATE requests SET status=?,reason=?,updated=CURRENT_TIMESTAMP WHERE id=? AND status=?',(x.status,x.reason if x.status=='rejected' else '',rid,r['status']))
        if cur.rowcount!=1:raise HTTPException(409,'Request changed')
        return {'ok':True}
