free; within 40 "hotspot up with 32 MB" hotspot; relay_set ON; sleep 6; within 20 "MQTT client running (it retries every 10 s)" 'pidof mosquitto_sub'
dropbearkey -t rsa -s 2048 -f /tmp/k >/dev/null 2>&1; for i in 1 2 3 4 5; do cat /usr/sbin/* > /dev/null; done
check "nothing killed for lack of memory" '! dmesg | grep -qi "out of memory\|oom-kill"'; free; dmesg | grep -i 'Memory:'; for p in $(ls /proc | grep '^[0-9]'); do [ -f /proc/$p/status ] && echo "$(sed -n 's/^RssAnon:[^0-9]*\([0-9]*\).*/\1/p' /proc/$p/status) $(sed -n 's/^Name:\t//p' /proc/$p/status)"; done | sort -rn | head -8
