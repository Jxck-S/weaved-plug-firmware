sleep 1; cd /tmp; for k in sd_mod libata ata_piix block2mtd; do insmod /tmp/w/$k.ko 2>&1; done; sleep 2; cat /proc/partitions; for d in sdb1 sdb2 sdc; do echo "/dev/$d,65536" > /sys/module/block2mtd/parameters/block2mtd; done; cat /proc/mtd
m(){ sed -n "s|^mtd\([0-9]*\):.*\"$1\"|\1|p" /proc/mtd; }
mkdir -p /ov /new; mount -t jffs2 /dev/mtdblock$(m "/dev/sdb2") /ov || echo "FAIL jffs2 mount"
L(){ (cd /ov; find . -type f | grep -v "live\|after" | sort | while read -r f; do md5sum "$f"; done; find . -type l | sort) | md5sum; }
echo "FILES $(L)"; echo "COUNT $(find /ov -type f | wc -l)"
. /tmp/w/env.sh
if [ "$PHASE" = 2 ]; then cat /ov/live 2>/dev/null; echo again > /ov/live2 && sync && echo "WRITABLE yes"; dmesg | grep -i 'jffs2.*\(err\|crc\)' | head -5; echo ALLDONE; exit; fi
mount -t overlayfs overlayfs:/ov -o lowerdir=/,upperdir=/ov /new && echo "overlay mounted"
echo "LIVE file written just before install" > /new/live; [ -n "$WRITER" ] && { exec 7>/new/live3; echo x >&7; }
export N_UB="/dev/sdc" N_FW="/dev/sdb1" N_ENV="Board Config" OVERLAY=/ov ROOTMNT=/new STOP_AT
echo "sysfs flag of the locked partition: $(cat /sys/class/mtd/mtd$(m 'Board Config')/flags)"; (echo x > /dev/mtd$(m 'Board Config')) 2>&1 | head -1
mkfifo /tmp/pipe; if [ -n "$BALLAST" ]; then mount -o remount,size=60M /tmp; echo 3 > /proc/sys/vm/drop_caches; b=$(( $(awk '/^MemFree/{print $2}' /proc/meminfo) - $BALLAST )); dd if=/dev/zero of=/tmp/ballast bs=1024 count=$b 2>/dev/null; echo "free now: $(awk '/^MemFree/{print $2}' /proc/meminfo) KB"; fi
/tmp/w/slotb-test check; echo "check rc $?"
(wget -q -O - http://10.0.2.2:8000/image; [ -n "$STALLED" ] && sleep 40) > /tmp/pipe & /tmp/w/slotb-test $CMD < /tmp/pipe; echo "slotb rc $?"; echo still > /new/after && echo "SETTINGS WRITABLE after refusal"; sync; echo ALLDONE
