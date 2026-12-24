#!/bin/bash
# run.sh t1..t5 : one scenario in its own container
n=$1; cat /p/tests/lib.sh /p/tests/$n.sh > /tmp/$n.sh; sed -i "s/@UITIME@/${UITIME:-75}/" /tmp/$n.sh; L=${LIMIT:-170}
printf 'listener 1883 0.0.0.0\nallow_anonymous true\n' > /tmp/m.conf; [ $n = t14 ] || mosquitto -c /tmp/m.conf -d >/dev/null 2>&1
if [ $n = t12 ]; then python3 - <<'P'
import glob
f=open('/b/mtd3-firmware.bin','rb').read(); d=bytearray(f[0x540000:]); open('/tmp/a.img','wb').write(d); E=0x10000; B=0x7c0000-0x590000
new=open(glob.glob('/w/out/plug/bin/*sysupgrade.bin')[0],'rb').read()
used=[i for i in range(0,len(d),E) if d[i:i+2]==b'\x85\x19' and d[i+12:i+E].count(b'\xff')<E-12]
free=[i for i in range(E,B,E) if i not in used]
for i in [u for u in used if u>=B]:
    j=free.pop(0); d[j:j+E]=d[i:i+E]; print('moved block',hex(0x590000+i),'->',hex(0x590000+j))
d[B:]=b'\xff'*(len(d)-B); d[B:B+len(new)]=new; open('/tmp/d.img','wb').write(d)
P
export QARGS="-drive file=/tmp/a.img,format=raw,if=ide,index=2 -drive file=/tmp/d.img,format=raw,if=ide,index=3"; fi
if [ $n = t13 ]; then cp /w/out/plug/bin/*sysupgrade.bin /tmp/fw.img; truncate -s 5M /tmp/fw.img; export QARGS="-drive file=/tmp/fw.img,format=raw,if=ide,index=2"; fi
if [ $n = t5 ]; then cp /b/mtd1-u-boot-env.bin /tmp/env.img; export QARGS="-drive file=/tmp/env.img,format=raw,if=ide,index=2"; fi
case $n in t21|t22|t24|t25|t29) export QARGS="-drive file=/tmp/ns.img,format=raw,if=ide,index=2"; cp /w/out/tools/newns /tmp/ns.img; truncate -s 1M /tmp/ns.img ;; esac
if [ $n = t23 ] || [ $n = t26 ] || [ $n = t27 ]; then cp /w/out/plug/bin/*sysupgrade.bin /tmp/fw.img; stat -c %s /tmp/fw.img > /tmp/fwsize; head -c 65536 /b/mtd1-u-boot-env.bin > /tmp/env.img; cat /tmp/fw.img >> /tmp/env.img; truncate -s 5M /tmp/env.img; head -c 8519680 /dev/zero | tr '\0' '\377' > /tmp/slotb.img
 export WAITEXIT=1 QARGS="-drive file=/tmp/env.img,format=raw,if=ide,index=2 -drive file=/tmp/slotb.img,format=raw,if=ide,index=3"; sed -i "s/@SIZE@/$(cat /tmp/fwsize)/" /tmp/$n.sh; fi
[ $n = t4 ] && export WAITEXIT=1
if [ $n = t3 ]; then (
 for i in $(seq 80); do grep -q MQTTREADY /tmp/log 2>/dev/null && break; sleep 1; done; sleep 6; g(){ mosquitto_sub -h 127.0.0.1 -t "$1" -C 1 -W 5; }; k(){ [ "$2" = "$3" ] && echo "PASS mqtt $1" || echo "FAIL mqtt $1: got '$2'"; }
 k online "$(g weaved_test/availability)" online; k "state off" "$(g weaved_test/state)" OFF
 mosquitto_pub -h 127.0.0.1 -t weaved_test/set -m ON; sleep 3; k "command ON" "$(g weaved_test/state)" ON
 mosquitto_pub -h 127.0.0.1 -t weaved_test/set -m 'junk; reboot'; sleep 3; k "junk ignored" "$(g weaved_test/state)" ON
 g homeassistant/switch/weaved_test/config | python3 -c 'import sys,json; d=json.load(sys.stdin); print("PASS mqtt discovery JSON", d["command_topic"], d["device"]["sw_version"])'
 pkill mosquitto; sleep 6; mosquitto -c /tmp/m.conf -d >/dev/null 2>&1; sleep 40; k "back after broker restart" "$(g weaved_test/availability)" online; touch /tmp/d ) > /tmp/mq & fi
[ $n = t26 ] && (for i in $(seq 90); do grep -q APIREADY /tmp/log 2>/dev/null && break; sleep 1; done; python3 - <<'P'
import urllib.request as u,time
B='http://127.0.0.1:8080/api'; n=int(open('/tmp/fwsize').read()); t=time.time()
while time.time()-t<60:
    try: u.urlopen(B+'/hello',timeout=5); break
    except Exception as e: time.sleep(1)
print('web server answered after %.0fs'%(time.time()-t))
r=u.urlopen(u.Request(B+'/login',b'{"user":"admin","password":"testpassword"}',{'Content-Type':'application/json'}),timeout=30); c=r.headers['Set-Cookie'].split(';')[0]; t=time.time()
r=u.urlopen(u.Request(B+'/system/update',open('/tmp/fw.img','rb').read()[:n],{'Content-Type':'application/octet-stream','Cookie':c}),timeout=120); print('PASS upload accepted in %.0fs'%(time.time()-t),r.read())
P
) > /tmp/mq 2>&1 &
[ $n = t20 ] && (for i in $(seq 80); do grep -q APIREADY /tmp/log 2>/dev/null && break; sleep 1; done; python3 /p/tests/api_test.py; echo APIDONE; touch /tmp/vmdone) > /tmp/mq 2>&1 &
python3 /p/tests/vm.py ${MEM:-64} /tmp/$n.sh $L 2>&1 | tee /tmp/log | grep -vE '^\[ *[0-9.]+\]'; wait; cat /tmp/mq 2>/dev/null
[ $n = t5 ] && python3 - <<'P'
import zlib,struct
a=open('/b/mtd1-u-boot-env.bin','rb').read(); b=open('/tmp/env.img','rb').read()[:65536]
f=lambda e:dict(x.split(b'=',1) for x in e[4:0x1000].split(b'\0\0')[0].split(b'\0'))
A,B=f(a),f(b); print('PASS' if zlib.crc32(b[4:0x1000])==struct.unpack('<I',b[:4])[0] else 'FAIL','bootloader-format CRC valid after writes'); print('changed settings:',{k:(A.get(k),B.get(k)) for k in {*A,*B} if A.get(k)!=B.get(k)}); print('PASS' if a[0x1000:]==b[0x1000:] else 'FAIL','rest of the block untouched')
P
true
{ [ $n = t23 ] || [ $n = t26 ]; } && python3 - <<'P'
import zlib,gzip,io,tarfile
n=int(open('/tmp/fwsize').read()); a=open('/tmp/fw.img','rb').read()[:n]; b=open('/tmp/slotb.img','rb').read(); e=open('/tmp/env.img','rb').read()
i=a.rfind(b'\xde\xad\xc0\xde'); i=i if i>0 else n; print('PASS' if a[:i]==b[:i] else 'FAIL',f'slot B matches the image up to its settings area ({i} bytes)'); j=b.find(b'\x85\x19',i); print('PASS' if j>=0 and b'sysupgrade.tgz' in b[j:] else 'FAIL','settings were carried over')
s=dict(x.split(b'=',1) for x in e[4:0x1000].split(b'\0\0')[0].split(b'\0')); print('PASS' if (s[b'bootstate'],s[b'check_boot'])==(b'3',b'0') else 'FAIL','next start is a one-time trial',s[b'bootstate'],s[b'check_boot'])
P
true
