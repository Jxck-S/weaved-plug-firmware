#!/usr/bin/env python3
"""vm.py <mem MB> <guest script> [seconds]: boot the emulator image, run the script as root on the console."""
import sys,subprocess,socket,time,re,os,gzip,shutil,glob
mem,script,limit=sys.argv[1],sys.argv[2],int(sys.argv[3]) if len(sys.argv)>3 else 150
w='/tmp/vm'; os.makedirs(w,exist_ok=True); b=glob.glob('/w/out/emu/bin/')[0]
with gzip.open(glob.glob(b+'*rootfs-squashfs.img.gz')[0]) as i, open(w+'/r.img','wb') as o: shutil.copyfileobj(i,o)
with open(w+'/r.img','ab') as o: o.truncate(64<<20)
d=open(script,'rb').read(); open(w+'/s.img','wb').write(d+b'\n'*(1<<20)-0 if False else d+b'\n'*((1<<20)-len(d)))
q=subprocess.Popen(['qemu-system-mipsel','-M','malta','-cpu','24KEc','-m',mem,'-nographic','-monitor','none']+([] if 'REBOOT' in os.environ else ['-no-reboot'])+['-kernel',glob.glob(b+'*vmlinux.elf')[0],
 '-append','console=ttyS0 root=/dev/sda rootfstype=squashfs '+os.environ.get('APPEND',''),'-drive',f'file={w}/r.img,format=raw,if=ide,index=0','-drive',f'file={w}/s.img,format=raw,if=ide,index=1',
 '-nic',os.environ.get('NIC','user,model=pcnet,hostfwd=tcp::2222-:22,hostfwd=tcp::8080-:80')]+os.environ.get('QARGS','').split(),stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
os.set_blocking(q.stdout.fileno(),False); buf=b''; t0=time.time(); st=0
while time.time()-t0<limit:
    c=q.stdout.read()
    if c: buf+=c; sys.stdout.write(c.decode('latin1')) if st>=2 or 'V' in os.environ else None; sys.stdout.flush()
    if 'REBOOT' in os.environ and st==2 and buf.count(b'0.000000] Linux version')>1: buf=buf[buf.rfind(b'0.000000] Linux version'):]; st=0; print('[restarted]') # start the script again
    if q.poll() is not None and not c: print(f'\n[VM exited after {time.time()-t0:.0f}s]'); break
    if st==0 and b'activate this console' in buf: q.stdin.write(b'\n'); q.stdin.flush(); st=1; print(f'[console after {time.time()-t0:.0f}s]')
    if st==1 and re.search(rb'root@[^\n]*# ?$',buf): time.sleep(float(os.environ.get('SETTLE','8'))); q.stdin.write(b'dmesg -n 1; sh /dev/sdb; echo ALL""DONE\n'); q.stdin.flush(); st=2
    if st==2 and b'ALLDONE' in buf and 'WAITEXIT' not in os.environ: break
    if os.path.exists('/tmp/vmdone'): break
    time.sleep(.1)
else: print('\n[TIME LIMIT]')
if st<2: print(buf[-3000:].decode('latin1'))
q.kill()
