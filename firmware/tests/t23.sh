modprobe block2mtd 2>/dev/null; B=$(ls -d /sys/block/sd* | while read -r d; do [ "$(cat $d/size)" = 16640 ] && basename $d; done); echo "slot B disk: $B"
echo "/dev/$B,65536,firmware" > /sys/module/block2mtd/parameters/block2mtd; cat /proc/mtd; echo "/dev/sdc 0x0 0x1000 0x10000" > /etc/fw_env.config; mkdir -p /tmp/sysinfo; echo weaved,smartplug > /tmp/sysinfo/board_name
[ -e /lib/upgrade/platform.sh ] || echo 'PART_NAME=firmware; REQUIRE_IMAGE_METADATA=1' > /lib/upgrade/platform.sh   # same as the plug's own file
dd if=/dev/sdc bs=64k skip=1 2>/dev/null | head -c @SIZE@ > /tmp/fw.bin; fw_setenv bootstate 2; fw_setenv check_boot 0; touch /etc/plug/confirmed
check "good image passes" 'plug-update check /tmp/fw.bin'
for o in 100 200000 3000000 4200000; do cp /tmp/fw.bin /tmp/bad.bin; printf X | dd of=/tmp/bad.bin bs=1 seek=$o conv=notrunc 2>/dev/null; check "one changed byte at $o is refused" '! plug-update check /tmp/bad.bin >/dev/null'; done
head -c 3000000 /tmp/fw.bin > /tmp/bad.bin; check "cut-off file is refused" '! plug-update check /tmp/bad.bin >/dev/null'; rm /tmp/bad.bin
echo other,device > /tmp/sysinfo/board_name; cp /tmp/fw.bin /tmp/keep.bin; plug-update apply /tmp/fw.bin; check "failed start is undone" '[ "$(fw_printenv -n bootstate)" = 2 ] && [ -e /etc/plug/confirmed ] && [ ! -e /tmp/plug-updating ]'; echo weaved,smartplug > /tmp/sysinfo/board_name; mv /tmp/keep.bin /tmp/fw.bin
echo "user setting" >> /etc/plug/mqtt.conf; echo "UPDATE STARTS"; (sleep 1; plug-update apply /tmp/fw.bin) >/dev/null 2>&1 </dev/null & sleep 100; cat /tmp/plug-update.log; logread | tail -20; echo "FAIL no reboot after the update"; reboot -f
