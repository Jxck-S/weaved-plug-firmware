#!/usr/bin/env python3
"""Talks to the emulated plug's web API from outside, like a browser or script would."""
import json,sys,time,urllib.request,urllib.error
B='http://127.0.0.1:8080'
def rq(m,p,b=None,h={},raw=None):
    d=raw if raw is not None else (json.dumps(b).encode() if b is not None else None); r=urllib.request.Request(B+p,data=d,method=m,headers={'Content-Type':'application/json',**h})
    try:
        with urllib.request.urlopen(r,timeout=40) as f: return f.status,f.read(),dict(f.headers)
    except urllib.error.HTTPError as e: return e.code,e.read(),dict(e.headers)
    except Exception as e: return 0,str(e).encode(),{}
J=lambda x:json.loads(x[1] or b'{}')
def ok(n,c,x=''): print('PASS' if c else 'FAIL','api:',n,'' if c else str(x)[:300],flush=True)
for _ in range(60):
    if rq('GET','/api/hello')[0]==200: break
    time.sleep(1)
r=rq('GET','/api/hello'); ok('hello without login',r[0]==200 and J(r)['loggedIn'] is False,r)
for m,p in (('GET','/api/status'),('GET','/api/switch'),('POST','/api/switch'),('GET','/api/wifi'),('POST','/api/wifi'),('GET','/api/wifi/scan'),('GET','/api/mqtt'),('POST','/api/mqtt'),('GET','/api/keys'),('POST','/api/keys'),('DELETE','/api/keys'),('GET','/api/account'),('POST','/api/account'),('GET','/api/logs'),('POST','/api/system/restart'),('POST','/api/system/reset'),('POST','/api/system/hotspot'),('POST','/api/system/keep'),('POST','/api/system/update')):
    r=rq(m,p,{} if m!='GET' else None); ok(f'{m} {p} refused without login',r[0]==401,r)
r=rq('POST','/api/login',{'user':'admin','password':'nope'}); ok('wrong password refused',r[0]==401,r)
t=time.time(); r=rq('POST','/api/login',{'user':'admin','password':'testpassword'}); ok('login works (%.1fs)'%(time.time()-t),r[0]==200,r); ck=r[2].get('Set-Cookie',''); ok('cookie is HttpOnly and SameSite','HttpOnly' in ck and 'SameSite=Strict' in ck,ck); C={'Cookie':ck.split(';')[0]}
r=rq('POST','/api/switch',{'state':'on'},{**C,'Content-Type':'text/plain'}); ok('cross-site form refused',r[0]==403,r); r=rq('POST','/api/switch',{'state':'on'},{**C,'Origin':'http://evil.example'}); ok('other origin refused',r[0]==403,r); r=rq('POST','/api/switch',{'state':'off'},{**C,'Origin':B}); ok('own origin accepted',r[0]==200,r)
for s,w in (('on','on'),('off','off'),('toggle','on')): r=rq('POST','/api/switch',{'state':s},C); ok('switch '+s,J(r).get('state')==w,r)
for b in ({'state':'on; reboot'},{'state':1},{},{'state':['on']}): r=rq('POST','/api/switch',b,C); ok('bad switch value %s'%b,r[0]==400,r)
r=rq('POST','/api/switch',raw=b'{oops',h=C); ok('broken JSON',r[0]==400,r); r=rq('POST','/api/switch',raw=b'x'*9000,h=C); ok('oversized body',r[0]==413,r)
r=rq('GET','/api/status',h=C); ok('status',r[0]==200 and J(r)['state']=='on' and J(r)['memory']['total']>0,r); print(r[1].decode()[:500])
r=rq('POST','/api/keys',{'name':'lamp script','scope':'switch'},C); k=J(r).get('key',''); kid=J(r).get('id'); ok('create switch-only key',r[0]==200 and len(k)>40,r)
K={'Authorization':'Bearer '+k}; r=rq('POST','/api/switch',{'state':'off'},{**K,'Content-Type':'text/plain'}); ok('key switches with no browser header',J(r).get('state')=='off',r); r=rq('GET','/api/mqtt',h=K); ok('switch-only key cannot read settings',r[0]==403,r); r=rq('GET','/api/switch',h=K); ok('key reads the switch',r[0]==200,r)
r=rq('GET','/api/switch',h={'Authorization':'Bearer '+k[:-1]+'0'}); ok('wrong key refused',r[0] in(401,) or k[-1]=='0',r); r=rq('GET','/api/keys',h=C); ok('key list never shows the secret',k not in r[1].decode() and 'hash' not in r[1].decode() and len(J(r)['keys'])==1,r)
r=rq('POST','/api/keys',{'name':'full','scope':'full'},C); FK={'Authorization':'Bearer '+J(r)['key']}; r=rq('GET','/api/mqtt',h=FK); ok('full key reads settings',r[0]==200,r); r=rq('POST','/api/keys',{'name':'x','scope':'full'},FK); ok('a key cannot create keys',r[0]==403,r)
r=rq('DELETE','/api/keys',{'id':kid},C); r2=rq('GET','/api/switch',h=K); ok('deleted key stops working',r[0]==200 and r2[0]==401,(r,r2))
m={'enabled':True,'host':'10.0.2.2','port':1883,'user':"o'brien $(reboot)",'password':"p'w`x`\"\\",'topic':'home/plug','name':"Jack's lamp"}
r=rq('POST','/api/mqtt',m,C); ok('save MQTT with awkward characters',r[0]==200,r); r=rq('GET','/api/mqtt',h=C); j=J(r); ok('MQTT reads back the same, password hidden',j['user']==m['user'] and j['name']==m['name'] and j['hasPassword'] and 'password' not in j,r)
for f,v in (('host','a b'),('host','x;reboot'),('port',0),('port','1883'),('topic','a/#'),('name','a"b'),('user','a\nb')): r=rq('POST','/api/mqtt',{**m,f:v},C); ok(f'bad MQTT {f} {v!r}',r[0]==400,r)
time.sleep(14); r=rq('GET','/api/status',h=C); ok('MQTT reports connected',J(r)['mqtt']['state']=='connected',J(r)['mqtt'])
rq('POST','/api/mqtt',{**m,'port':1999},C); time.sleep(12); r=rq('GET','/api/status',h=C); ok('wrong broker port shows an error',J(r)['mqtt']['state']=='error' and J(r)['mqtt']['detail'],J(r)['mqtt']); rq('POST','/api/mqtt',{**m,'enabled':False},C); time.sleep(6); r=rq('GET','/api/status',h=C); ok('MQTT can be turned off',J(r)['mqtt']['state']=='off',J(r)['mqtt'])
w={'ssid':'Home Net','password':'correct horse','mode':'static','ip':'10.99.0.77','prefix':24,'gateway':'10.99.0.1','dns':''}
for f,v in (('ip','10.99.0.300'),('ip','10.99.0.0'),('ip','10.99.0.255'),('ip',"1.2.3.4'; reboot"),('gateway','10.98.0.1'),('gateway','10.99.0.77'),('prefix',33),('dns','x'),('mode','auto'),('ssid',''),('ssid','x'*33),('password','short')): r=rq('POST','/api/wifi',{**w,f:v},C); ok(f'bad network {f} {str(v)[:20]!r}',r[0]==400,r)
r=rq('POST','/api/system/update',raw=b'\0'*2000000,h={**C,'Content-Type':'application/octet-stream'}); ok('junk update refused',r[0]==400,r); r=rq('POST','/api/system/update',raw=b'x',h=C); ok('tiny update refused',r[0]==400,r); r=rq('POST','/api/system/reset',{},C); ok('reset needs confirmation',r[0]==400,r)
r=rq('POST','/api/account',{'current':'bad','user':'jack','password':'newpassword1'},C); ok('login change needs current password',r[0]==403,r); r=rq('POST','/api/account',{'current':'testpassword','user':'jack','password':'newpassword1'},C); ok('change login',r[0]==200,r)
r=rq('POST','/api/login',{'user':'admin','password':'testpassword'}); ok('old login refused',r[0]==401,r); r=rq('POST','/api/login',{'user':'jack','password':'newpassword1'}); ok('new login works',r[0]==200,r); r=rq('GET','/api/account',h=C); ok('account shows the new user name',J(r).get('user')=='jack',r)
r=rq('POST','/api/logout',{},C); r=rq('GET','/api/status',h=C); ok('logout ends the session',r[0]==401,r)
c=[rq('POST','/api/login',{'user':'jack','password':'guess%d'%i})[0] for i in range(7)]; ok('repeated guessing is locked out',429 in c,c)
r=rq('GET','/generate_204'); ok('unknown pages show the app (hotspot pop-up)',b'Weaved Plug' in r[1],r); r=rq('GET','/api/../../etc/shadow'); ok('no path escape',b'root:' not in r[1],r); r=rq('GET','/api/nope'); ok('unknown endpoint',r[0]==404,r)
