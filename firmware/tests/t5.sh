echo "/dev/sdc 0x0 0x1000 0x10000" > /etc/fw_env.config
fw_printenv > /tmp/before; check "reads the plug's real boot settings" 'grep -qx bootstate=0 /tmp/before && ! grep -qi "bad crc" /tmp/before'
fw_setenv bootstate 3; fw_setenv check_boot 1; check "trial state set" '[ $(fw_printenv -n bootstate) = 3 ]'
check "plug-confirm succeeds" plug-confirm; check "confirmed: state 2" '[ $(fw_printenv -n bootstate) = 2 ] && [ -e /etc/plug/confirmed ]'
rm /etc/plug/confirmed; echo "/dev/mtd9 0x0 0x1000 0x10000" > /etc/fw_env.config; check "plug-confirm admits failure when it cannot write" '! plug-confirm'; check "and does not mark itself confirmed" '[ ! -e /etc/plug/confirmed ]'
sync; echo 3 > /proc/sys/vm/drop_caches; sleep 2
