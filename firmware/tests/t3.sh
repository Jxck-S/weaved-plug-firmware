b(){ ACTION=released SEEN=$1 /etc/rc.button/reset; }
within 60 "start finished" 'pgrep -f /usr/sbin/plug-mqtt && logread | grep -q plug-net'; sleep 3; relay_set OFF; b 0; check "tap turns on" '[ $(relay_get) = ON ]'; b 1; check "tap turns off" '[ $(relay_get) = OFF ]'
b 3; check "3 s hold does nothing" '[ $(relay_get) = OFF ] && [ ! -e /tmp/plug-ap-request ]'
b 7; sleep 1; check "7 s hold requests hotspot" 'logread | grep -q "hotspot requested"'
relay_set ON; within 25 "relay state saved" 'grep -qx ON /etc/plug/relay.state'
echo 0 > $RELAY; /etc/init.d/plug-relay start; check "state restored at boot: on" '[ $(relay_get) = ON ]'
echo garbage > /etc/plug/relay.state; /etc/init.d/plug-relay start; check "corrupt state file means off" '[ $(relay_get) = OFF ]'
echo MQTTREADY; within 60 "test driver finished" '[ -e /tmp/never ]' >/dev/null
