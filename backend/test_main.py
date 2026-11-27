from fastapi.testclient import TestClient
from main import app

def test_two_devices(tmp_path,monkeypatch):
    monkeypatch.setenv('BETAVAN_DB',str(tmp_path/'test.sqlite'));monkeypatch.setenv('BETAVAN_INVITE','pilot-test')
    a,b,c=TestClient(app),TestClient(app),TestClient(app)
    common=dict(password='demo-only-pass',invite='pilot-test',gender='female',province='تهران',city='تهران',region='2',hood='سعادت آباد',subject='ریاضی',grade='نهم',mode='آنلاین')
    def reg(client,name,role):
        r=client.post('/register',json=dict(common,username=name,name=name,role=role));assert r.status_code==200,r.text
        client.headers['Authorization']='Bearer '+r.json()['token'];return r.json()['user']['id']
    reg(a,'student','student');tid=reg(b,'teacher','teacher');reg(c,'another','teacher')
    assert len(a.get('/teachers',params=dict(subject='ریاضی',grade='نهم',mode='آنلاین')).json())==2
    r=a.post('/requests',json=dict(teacher_id=tid,subject='ریاضی',grade='نهم',mode='آنلاین'));assert r.status_code==200,r.text;rid=r.json()['id']
    assert b.get('/requests').json()[0]['id']==rid
    assert c.get('/requests').json()==[]
    assert c.patch(f'/requests/{rid}',json={'status':'accepted'}).status_code==404
    assert a.patch(f'/requests/{rid}',json={'status':'accepted'}).status_code==409
    assert b.patch(f'/requests/{rid}',json={'status':'rejected','reason':'وقت ندارم'}).status_code==200
    assert a.get('/requests').json()[0]['reason']=='وقت ندارم'
    r=a.post('/requests',json=dict(teacher_id=tid,subject='ریاضی',grade='نهم',mode='آنلاین'));rid=r.json()['id']
    assert b.patch(f'/requests/{rid}',json={'status':'accepted'}).status_code==200
    assert b.patch(f'/requests/{rid}',json={'status':'completed'}).status_code==200
    assert a.get('/requests').json()[0]['status']=='completed'
    assert TestClient(app).get('/requests').status_code==401
