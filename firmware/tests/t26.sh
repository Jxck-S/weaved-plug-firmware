modprobe block2mtd 2>/dev/null; B=$(ls -d /sys/block/sd* | while read -r d; do [ "$(cat $d/size)" = 16640 ] && basename $d; done); echo "slot B disk: $B"
echo "/dev/$B,65536,firmware" > /sys/module/block2mtd/parameters/block2mtd; cat /proc/mtd; echo "/dev/sdc 0x0 0x1000 0x10000" > /etc/fw_env.config; mkdir -p /tmp/sysinfo; echo weaved,smartplug > /tmp/sysinfo/board_name
[ -e /lib/upgrade/platform.sh ] || echo 'PART_NAME=firmware; REQUIRE_IMAGE_METADATA=1' > /lib/upgrade/platform.sh   # same as the plug's own file
fw_setenv bootstate 2; fw_setenv check_boot 0; touch /etc/plug/confirmed; ip route add default via 10.0.2.2 2>/dev/null
printf "ENABLED='1'\nPASSCODE='34567890'\nDISCRIMINATOR='1234'\nSERIAL='t'\n" > /etc/plug/matter.conf; /etc/init.d/plug-matter start; within 20 "Matter is running during the update" 'grep -q MT: /tmp/plug-matter.status'
echo 3 > /proc/sys/vm/drop_caches; free; echo APIREADY; for i in $(seq 60); do sleep 2; [ -e /tmp/plug-updating ] && free | sed -n 2p; done; cat /tmp/plug-update.log; logread | tail; echo "FAIL no reboot after the update"; reboot -f
