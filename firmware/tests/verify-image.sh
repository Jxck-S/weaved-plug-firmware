#!/bin/bash
# Static checks of the finished plug image. Prints PASS/FAIL, never secrets.
O=/w/out/plug; I=$(ls $O/bin/*sysupgrade.bin); W=$(mktemp -d); ok(){ if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fi; }
python3 - $I $O/loader.bin $W <<'P'
import sys,struct,zlib,re
b=open(sys.argv[1],'rb').read(); l=open(sys.argv[2],'rb').read(); h=struct.unpack('>7I4B',b[:32]); n=h[3]
def ok(m,c): print(('PASS ' if c else 'FAIL ')+m)
ok('uImage magic, header CRC',h[0]==0x27051956 and zlib.crc32(b[:4]+bytes(4)+b[8:64])==h[1])
ok('data CRC',zlib.crc32(b[64:64+n])==h[6]); ok('arch MIPS, kernel, uncompressed, load=entry=0x80000000',h[8:11]==(5,2,0) and h[4]==h[5]==0x80000000)
ok('payload is our loader',b[64:64+n]==l); ok('payload under 3 MB copy limit (%d)'%n,n<0x300000)
r=b.find(b'hsqs',64+n); ok('squashfs right after kernel at 0x%x'%r,0<=r-(64+n)<0x10000)
sq=struct.unpack('<Q',b[r+40:r+48])[0]; ok('squashfs complete',r+sq<=len(b)); ok('fits slot B (%d of %d)'%(len(b),0x820000),len(b)<0x820000-0x50000*4)
ok('settings space at least 1 MB (%d KB)'%((0x820000-len(b))//1024),0x820000-len(b)>1<<20)
m=re.search(rb'\{[^{}]*"supported_devices".*',b[r+sq:],re.S); print('metadata:',m.group(0)[:260] if m else 'NONE')
open(sys.argv[3]+'/r.sq','wb').write(b[r:r+sq])
P
unsquashfs -q -d $W/r $W/r.sq >/dev/null 2>&1; R=$W/r
for f in usr/sbin/plug-{lib,net,dhcp,mqtt,trial,confirm,setwifi} etc/init.d/plug-{net,mqtt,trial,relay} etc/rc.button/reset; do cmp -s /p/files/$f $R/$f || echo "FAIL content $f"; done; echo "PASS scripts compared with source"
echo "missing commands:"; for c in sh cat ls grep sed ip iw sleep kill killall logger udhcpc hexdump wpa_supplicant hostapd dnsmasq mosquitto_pub mosquitto_sub fw_printenv fw_setenv jffs2reset reboot sync touch mv rm mkdir chmod dropbear sysupgrade mtd umask printf; do [ -e $R/bin/$c ] || [ -e $R/sbin/$c ] || [ -e $R/usr/bin/$c ] || [ -e $R/usr/sbin/$c ] || [ -L $R/usr/sbin/$c ] || [ -L $R/bin/$c ] || echo "  $c"; done
ok 'SSH key present, 600' '[ "$(stat -c %a $R/etc/dropbear/authorized_keys)" = 600 ] && grep -q ^ssh-rsa $R/etc/dropbear/authorized_keys'
ok 'root password hash set' 'grep -q "^root:\$6\\$" $R/etc/shadow'
ok 'wpa.conf present, 600' '[ "$(stat -c %a $R/etc/plug/wpa.conf)" = 600 ] && grep -q ^network= $R/etc/plug/wpa.conf'
ok 'radio driver' 'ls $R/lib/modules/*/rt2800soc.ko >/dev/null'; ok 'leds driver' 'ls $R/lib/modules/*/leds-gpio.ko >/dev/null'; ok 'button driver' 'ls $R/lib/modules/*/gpio-button-hotplug.ko >/dev/null'
ls $R/etc/rc.d | tr '\n' ' '; echo; cat $R/etc/shadow | cut -d: -f1 | tr '\n' ' '; echo; cut -d: -f1 $R/etc/passwd | tr '\n' ' '; echo; ls $R/etc/uci-defaults $R/lib/preinit; cat $R/etc/config/dropbear; wc -l < $O/manifest
