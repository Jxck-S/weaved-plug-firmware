echo "at test start [$(up)s]: plug-net=$(pgrep -f /usr/sbin/plug-net | tr "\n" " ") boot finished=$(logread | grep -c "init complete")"
within 60 "start finished" "logread | grep -q 'init complete' && pgrep -f /usr/sbin/plug-net"; N=$(pgrep -f /usr/sbin/plug-net | head -1)
dd if=/dev/sdc of=/tmp/fw.bin bs=64k 2>/dev/null; ls -la /tmp/fw.bin; sysupgrade -n /tmp/fw.bin > /tmp/o 2>&1; rc=$?; tail -4 /tmp/o
check "ordinary upgrade is refused" '[ '$rc' != 0 ] && grep -q "no rollback" /tmp/o'; sleep 5; check "and the system keeps running" 'pgrep -f /usr/sbin/plug-net >/dev/null'
check "same network manager as before the attempt" "[ -d /proc/$N ]"
