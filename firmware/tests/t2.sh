router_up; plug-setwifi "Home Net" "correct horse"; within 80 "online" online
killall -9 udhcpc; kill $(cat /var/run/plug/wpa.pid); within 140 "recovers after the Wi-Fi client is killed" online; sleep 5; check "still online" online
