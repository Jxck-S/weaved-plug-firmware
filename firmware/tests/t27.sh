modprobe block2mtd 2>/dev/null; B=$(ls -d /sys/block/sd* | while read -r d; do [ "$(cat $d/size)" = 16640 ] && basename $d; done); echo "slot B disk: $B"
echo "/dev/$B,65536,firmware" > /sys/module/block2mtd/parameters/block2mtd; cat /proc/mtd; echo "/dev/sdc 0x0 0x1000 0x10000" > /etc/fw_env.config; mkdir -p /tmp/sysinfo; echo weaved,smartplug > /tmp/sysinfo/board_name
[ -e /lib/upgrade/platform.sh ] || echo 'PART_NAME=firmware; REQUIRE_IMAGE_METADATA=1' > /lib/upgrade/platform.sh   # same as the plug's own file
dd if=/dev/sdc bs=64k skip=1 2>/dev/null | head -c @SIZE@ > /tmp/fw.bin; fw_setenv bootstate 2; fw_setenv check_boot 0; touch /etc/plug/confirmed
mv /sbin/sysupgrade /sbin/su.real; printf '#!/bin/sh\ncase "$1" in -T|-b) exec /sbin/su.real "$@" ;; esac\nexit 1\n' > /sbin/sysupgrade; chmod 755 /sbin/sysupgrade
md5sum /dev/mtd0 > /tmp/m1; plug-update apply /tmp/fw.bin; md5sum /dev/mtd0 > /tmp/m2
check "installer never started: undone, flash untouched" 'cmp /tmp/m1 /tmp/m2 && [ "$(fw_printenv -n bootstate)" = 2 ] && [ -e /etc/plug/confirmed ] && [ ! -e /tmp/plug-updating ]'; sleep 3; check "web and MQTT run again" 'pidof uhttpd && pgrep -f /usr/sbin/plug-mqtt'; reboot -f
