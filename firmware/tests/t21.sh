nsrouter; plug-setwifi "Home Net" "correct horse"; short; within 60 "online with DHCP" online; login
check "router really answers" 'ping -c1 -W2 10.99.0.1'
check "static IP accepted" 'api POST /wifi "$ST" | grep -q "\"confirm\": true"'; within 40 "waits for a visit at the new address" '[ "$(state)" = trial ]'
check "router reaches the plug at the static address" 'inrouter "ping -c 2 -W 2 10.99.0.77" | grep -q rc=0'
within 75 "nobody visits: back on DHCP" '[ "$(state)" = online ] && [ ! -e /etc/plug/net.trial ] && ! ip addr show wlan0 | grep -q 10.99.0.77'; check "no static settings left" '[ ! -e /etc/plug/net.conf ] || ! grep -q static /etc/plug/net.conf'
api POST /wifi "$ST" >/dev/null; within 40 "static again" '[ "$(state)" = trial ]'; check "a second change is refused meanwhile" 'api POST /wifi "$ST" | grep -q "409"'; within 10 "visited: kept" '[ "$(state)" = online ] && [ ! -e /etc/plug/net.trial ]'
/etc/init.d/plug-net restart; sleep 2; within 40 "static survives a restart" '[ "$(state)" = online ] && ip addr show wlan0 | grep -q 10.99.0.77'; check "gateway and DNS set" 'ip route | grep -q "default via 10.99.0.1" && grep -q 10.99.0.1 /tmp/resolv.conf'
