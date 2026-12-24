nsrouter; plug-setwifi "Home Net" "correct horse"; within 80 "online" online
within 20 "web and MQTT start after Wi-Fi" 'pidof uhttpd && pgrep -f /usr/sbin/plug-mqtt'; check "Wi-Fi program is protected" '[ "$(cat /proc/$(cat /var/run/plug/wpa.pid)/oom_score_adj)" = -900 ]'
kill -9 $(cat /var/run/plug/wpa.pid); sleep 6; within 60 "Wi-Fi program killed: back quickly" online; check "without the hotspot" '! logread | grep -A99 "died\|link lost" | grep -q "hotspot on"'
/etc/init.d/plug-net restart; sleep 3; W=$(cat /var/run/plug/wpa.pid); kill -9 $W; sleep 3; within 60 "killed while still connecting: back too" online; check "services were started once" '[ "$(pgrep -f "/usr/sbin/uhttpd" | wc -l)" = 1 ]'
