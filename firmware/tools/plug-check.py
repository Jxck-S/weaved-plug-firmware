"""plug-check.py http://PLUG_IP <file with the web password>
Checks a running plug through its web page and API. Creates and deletes one API key; never changes the relay."""
import sys,json,time,urllib.request as u,urllib.error
B=sys.argv[1].rstrip('/'); pw=open(sys.argv[2]).read().strip(); C={}
def rq(m,p,b=None,h=None):
    t=time.time()
    try: r=u.urlopen(u.Request(B+p,json.dumps(b).encode() if b is not None else None,{'Content-Type':'application/json',**(C if h is None else h)},method=m),timeout=40); s,d,hh=r.status,r.read(),r.headers
    except urllib.error.HTTPError as e: s,d,hh=e.code,e.read(),e.headers
    return s,d,hh,time.time()-t
bad=[]
def ok(n,c,x=''): print('PASS' if c else 'FAIL',n,x); c or bad.append(n)
r=rq('GET','/'); ok('page loads',r[0]==200 and b'Weaved Plug' in r[1],'%.1fs, %d bytes'%(r[3],len(r[1])))
ok('settings need a login',rq('GET','/api/mqtt')[0]==401 and rq('POST','/api/switch',{'state':'off'})[0]==401)
r=rq('POST','/api/login',{'user':'admin','password':pw}); ok('login',r[0]==200); C={'Cookie':r[2]['Set-Cookie'].split(';')[0]}
r=rq('GET','/api/status'); s=json.loads(r[1]); ok('status',r[0]==200,'%.1fs'%r[3]); print({k:s[k] for k in('state','version','uptime','memory','netTrial','firmwareTrial')},s['mqtt'],s['wifi']['state'],s['wifi']['signal'],s['wifi']['ip'])
ok('MQTT connected',s['mqtt']['state']=='connected')
r=rq('GET','/api/wifi/scan'); n=json.loads(r[1]).get('networks',[]); ok('Wi-Fi scan on the real radio',len(n)>0,'%d networks, %.1fs'%(len(n),r[3])); ok('home network among them',s['wifi']['ssid'] in [x['ssid'] for x in n])
r=rq('POST','/api/keys',{'name':'install test','scope':'switch'}); k=json.loads(r[1]); K={'Authorization':'Bearer '+k['key']}
r=rq('GET','/api/switch',h=K); now=json.loads(r[1]).get('state'); ok('API key reads the switch',now in('on','off')); ok('API key can send commands',rq('POST','/api/switch',{'state':now},K)[0]==200); ok('switch-only key cannot change settings',rq('GET','/api/mqtt',h=K)[0]==403)
ok('test key deleted',rq('DELETE','/api/keys',{'id':k['id']})[0]==200 and rq('GET','/api/switch',h=K)[0]==401); rq('POST','/api/logout',{})
sys.exit(bool(bad))
