nsrouter; plug-setwifi "Home Net" "correct horse"; short; within 60 "online with DHCP" online; login
api POST /wifi '{"ssid":"Home Net","password":"wrong password","mode":"dhcp"}' >/dev/null; sleep 3; within 90 "wrong Wi-Fi password: old settings return" '[ "$(state)" = online ] && [ ! -e /etc/plug/net.trial ]'; check "old password is back" 'grep -q "correct horse" /etc/plug/wpa.conf'
check "scan finds the network" 'api GET /wifi/scan | grep -q "Home Net"'
