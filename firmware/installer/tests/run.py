#!/usr/bin/env python3
"""run.py <case>: full install on virtual flash holding the plug's real backup, then a second boot of the old kernel."""
import sys,os,subprocess,time,struct,zlib,glob,shutil,re,tarfile
c=sys.argv[1]; W='/tmp/v'; os.makedirs(W+'/w'); os.makedirs(W+'/srv'); B='/b/'; rd=lambda p:open(p,'rb').read(); fw=rd(B+'mtd3-firmware.bin'); envb=rd(B+'mtd1-u-boot-env.bin')
imgp=glob.glob('/w/out/plug/bin/*sysupgrade.bin')[0]; img=rd(imgp); env={}; cmd='install'; data=img; expect='install'
def setenv(e,**k):
    d=dict(x.split(b'=',1) for x in e[4:0x1000].split(b'\0\0')[0].split(b'\0')); d.update({a.encode():b.encode() for a,b in k.items()}); y=b'\0'.join(a+b'='+b for a,b in d.items()).ljust(0xffc,b'\0'); return struct.pack('<I',zlib.crc32(y))+y+e[0x1000:]
if c=='rehearse': data=b'THIS IS NOT FIRMWARE'*5000; cmd='rehearse'
elif c.startswith('cut'): env['STOP_AT']=c[3:]; expect='cut'
elif c=='lowmem': env['BALLAST']='1500'
elif c!='install':
    expect='refuse'
    if c=='badimage': data=img[:3000000]+bytes([img[3000000]^1])+img[3000001:]
    if c=='badkernel': data=img[:900000]+bytes([img[900000]^1])+img[900001:]
    if c=='otherimage': data=img.replace(b'weaved,smartplug',b'omnima,miniembpl')
    if c in('badimage','badkernel','otherimage','short','stall'): expect='abort'
    if c in('short','stall'): data=img[:2500000]
    if c=='stall': env['STALLED']='1'
    if c=='badheader': data=img[:20]+b'\x01'+img[21:]
    if c=='writer': env['WRITER']='1'
    if c=='slota': fw=fw[:2000000]+b'\x55\xaa'+fw[2000002:]
    if c=='bootstate': envb=setenv(envb,bootstate='2')
    if c=='envcrc': envb=envb[:50]+b'\x01'+envb[51:]
    if c=='rehearsegood': cmd='rehearse'
# disk: partition 1 = "firmware", partition 2 = the overlapping settings area
S=2048; ent=lambda s,n:b'\0\0\0\0\x83\0\0\0'+struct.pack('<II',s,n); mbr=bytearray(512); mbr[446:478]=ent(S,len(fw)//512)+ent(S+0x540000//512,(len(fw)-0x540000)//512); mbr[510:]=b'\x55\xaa'
def disk(f): return bytes(mbr)+bytes(S*512-512)+f+bytes(1<<20)
open(W+'/sdb','wb').write(disk(fw)); open(W+'/sdc','wb').write(rd(B+'mtd0-u-boot.bin')); open(W+'/pf','wb').write(b'\xff'*0x3e0000+envb+b'\xff'*0x10000)
shutil.copy('/w/out/inst/slotb-test',W+'/w/'); open(W+'/srv/image','wb').write(data); cmd+=' %d %08x'%((len(img),zlib.crc32(img)) if expect=='abort' and c!='otherimage' else (len(data),zlib.crc32(data))); shutil.copy('/p/installer/tests/guest.sh',W+'/w/'); [shutil.copy(k,W+'/w/') for k in glob.glob('/tmp/ko/*.ko')]; subprocess.Popen(['python3','-m','http.server','8000','-d',W+'/srv'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
def boot(phase):
    open(W+'/w/env.sh','w').write(f"PHASE={phase}\nCMD='{cmd}'\n"+''.join(f"{k}={v}\n" for k,v in env.items()))
    with tarfile.open(W+'/srv/w.tar','w') as t: t.add(W+'/w','w')
    open(W+'/sda','wb').write(bytes(1<<20))
    a=['qemu-system-mipsel','-M','malta','-cpu','24KEc','-m','64','-nographic','-monitor','none','-no-reboot','-kernel','/bb/openwrt-malta-le-vmlinux-initramfs.elf','-append','console=ttyS0','-drive',f'if=pflash,format=raw,file={W}/pf','-nic','user,model=pcnet']
    for i,d in enumerate(('sda','sdb','sdc')): a+=['-drive',f'file={W}/{d},format=raw,if=ide,index={i},cache=writethrough']
    q=subprocess.Popen(a,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT); os.set_blocking(q.stdout.fileno(),False); o=b''; t0=time.time(); st=0; last=0
    while time.time()-t0<75:
        x=q.stdout.read(); o+=x or b''
        if q.poll() is not None and not x: break
        if st<2 and b'init complete' in o and time.time()-last>3:
            if re.search(rb'root@[^\n]*# ?$',o): q.stdin.write(b'dmesg -n 1; ifconfig br-lan 10.0.2.15 || ifconfig eth0 10.0.2.15; sleep 3; cd /tmp; wget -q http://10.0.2.2:8000/w.tar; tar -xf w.tar; rm w.tar; sh /tmp/w/guest.sh\n'); st=2
            else: q.stdin.write(b'\n'); st=1
            q.stdin.flush(); last=time.time()
        if st==2 and b'ALLDONE' in o: break
        time.sleep(.1)
    else: print('FAIL time limit')
    q.kill(); q.wait(); o=o.decode('latin1'); return o[o.rfind('sh /tmp/w/guest.sh'):] if st==2 else 'NOBOOT '+o[-1500:]
o=boot(1)
if 'V' in os.environ or c in('install','lowmem'): print(o)
else: print('\n'.join(l for l in o.splitlines() if re.search('STOP|TEST|rc |refus|FAIL|again|WRITABLE|Nothing|writable',l)))
cnt=int((re.search(r'COUNT (\d+)',o) or [0,0])[1]); print('PASS' if cnt==17 else 'FAIL',c+': real settings loaded, files:',cnt); f1=(re.search('FILES (\w+)',o) or sys.exit(o)).group(1)
d=rd(W+'/sdb')[S*512:][:len(fw)]; e=rd(W+'/pf')[0x3e0000:][:0x10000]; ok=lambda m,x:print('PASS' if x else 'FAIL',c+':',m)
ok('slot A untouched',d[:0x540000]==fw[:0x540000]); ok('u-boot untouched',rd(W+'/sdc')[:0x30000]==rd(B+'mtd0-u-boot.bin')); ok('rest of env flash untouched',rd(W+'/pf')[:0x3e0000]==b'\xff'*0x3e0000)
val=zlib.crc32(e[4:0x1000])==struct.unpack('<I',e[:4])[0]; g=dict(x.split(b'=',1) for x in e[4:0x1000].split(b'\0\0')[0].split(b'\0')) if val else {}
o0=dict(x.split(b'=',1) for x in envb[4:0x1000].split(b'\0\0')[0].split(b'\0'))
sb=d[0x770000:]
if expect=='install': ok('slot B is exactly the image, rest erased',sb==data+b'\xff'*(len(sb)-len(data))); ok('boot setting armed, nothing else changed',val and {k:v for k,v in g.items() if o0.get(k)!=v}=={b'bootstate':b'3'} and len(g)==len(o0)); ok('installer rebooted by itself','ALLDONE' not in o)
if expect=='refuse': ok('refused with nothing written',('rc 2' in o.split('check rc')[-1]) and e==envb and data[:4096] not in sb and data[-4096:] not in sb); ok('system keeps working','SETTINGS WRITABLE' in o)
if expect=='abort': ok('not armed, rebooted by itself',e==envb and 'ALLDONE' not in o and 'Rebooting into the old' in o)
if expect=='cut': ok('power was cut there','TEST: power cut' in o); ok('still boots slot A (setting %s)'%('intact' if val else 'blank, bootloader default is A'),(val and g[b'bootstate']==b'0') or not val)
p2=boot(2); f2=re.search('FILES (\w+)',p2); ok('old firmware: every setting file intact on next boot',f2 and f2.group(1)==f1); ok('old firmware: last-minute file kept','LIVE file' in p2 or c in('slota','bootstate','envcrc') and 'LIVE' in p2); ok('old firmware: settings writable','WRITABLE yes' in p2)
if re.search('(?i)jffs2.*(err|crc)',p2): print('note:',re.findall('(?i).*jffs2.*(?:err|crc).*',p2)[:3])
