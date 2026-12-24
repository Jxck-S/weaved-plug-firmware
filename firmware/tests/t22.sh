nsrouter; plug-setwifi "Home Net" "correct horse"; short; within 60 "online with DHCP" online; login
api POST /wifi "$(echo "$ST" | sed 's/"gateway":"10.99.0.1"/"gateway":"10.99.0.9"/')" >/dev/null; sleep 3; within 100 "dead gateway: old settings return" '[ "$(state)" = online ] && [ ! -e /etc/plug/net.trial ] && ! ip addr show wlan0 | grep -q 10.99.0.77'; 
