"""plug-update.py http://PLUG_IP <file with the web password> <sysupgrade.bin>
Installs an image through the web API as a 15-minute trial. The plug restarts, which cuts power to its load."""
import sys,time,json,urllib.request as u,urllib.error
B=sys.argv[1].rstrip('/')+'/api'; pw=open(sys.argv[2]).read().strip(); fw=open(sys.argv[3],'rb').read()
def rq(p,d,h={}):
    try: r=u.urlopen(u.Request(B+p,d,{'Content-Type':'application/json',**h}),timeout=170); return r.status,r.read().decode(),r.headers
    except urllib.error.HTTPError as e: return e.code,e.read().decode(),e.headers
t=time.time(); s,b,h=rq('/login',json.dumps({'user':'admin','password':pw}).encode()); print('login',s,'%.1fs'%(time.time()-t))
if s!=200: sys.exit(1)
c={'Cookie':h['Set-Cookie'].split(';')[0]}; t=time.time(); s,b,_=rq('/system/update',fw,{**c,'Content-Type':'application/octet-stream'}); print('upload',s,b.strip(),'%.0fs'%(time.time()-t)); sys.exit(s!=200)
