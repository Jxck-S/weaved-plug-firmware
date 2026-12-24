check "no OpenWrt network service or stray wpad" '! pidof netifd && ! ps w | grep -q "[w]pad\|[m]ac80211.sh"'
within 40 "first boot with no saved Wi-Fi opens the hotspot" hotspot
iw phy phy1 interface add wlan1 type managed; ip link set wlan1 up
printf 'network={\n ssid="WeavedPlug-Setup"\n psk="testhotspot"\n}\n' > /tmp/c.conf; wpa_supplicant -B -D nl80211 -i wlan1 -c /tmp/c.conf -P /tmp/c.pid
within 25 "a phone can join the hotspot with its password" 'iw dev wlan1 link | grep -q "^Connected"'
printf '#!/bin/sh\n[ "$1" = bound ] && echo "$ip $router $dns" > /tmp/lease\n' > /tmp/ds; chmod +x /tmp/ds
udhcpc -i wlan1 -n -q -t 5 -T 2 -s /tmp/ds; cat /tmp/lease
check "the hotspot hands out an address, gateway and DNS" 'grep -q "^192.168.252.1[0-5][0-9] 192.168.252.1 192.168.252.1" /tmp/lease'
check "hotspot DNS answers with the plug" 'nslookup anything.example 192.168.252.1 | grep -q "Address.*192.168.252.1$"'
check "SSH is listening" 'netstat -ltn | grep -q ":22 "'
sleep 45; check "hotspot stays up while a phone is connected" hotspot
kill $(cat /tmp/c.pid); sleep 1; router_up
check "reject short password" '! plug-setwifi x short'; check "save new Wi-Fi from the hotspot" 'plug-setwifi "Home Net" "correct horse"'
within 60 "joins the newly entered Wi-Fi" online
check "hotspot is off when online" '! pidof hostapd | grep -qw "$(cat /var/run/plug/hostapd.pid 2>/dev/null || echo none)"'
