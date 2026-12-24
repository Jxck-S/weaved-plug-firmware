within 60 "started" 'pgrep -f /usr/sbin/plug-mqtt'; echo REANNOUNCE=300 >> /etc/plug/test.conf
M=$(command -v mosquitto_pub); cp $M /tmp/pub.real; printf '#!/bin/sh\nn=$(cat /tmp/pubn 2>/dev/null || echo 0); echo $((n+1)) > /tmp/pubn; [ $n -lt 3 ] && exit 1; exec /tmp/pub.real "$@"\n' > /tmp/pub.fake; chmod 755 /tmp/pub.fake; cp /tmp/pub.fake $M
/etc/init.d/plug-mqtt restart; within 20 "first messages fail: shown as error" 'grep -q error /tmp/plug-mqtt.status'; within 45 "repeated soon, not after 5 minutes" 'grep -q "^connected" /tmp/plug-mqtt.status && [ ! -e /tmp/plug-mqtt.again ]'
. /etc/plug/mqtt.conf; check "marked available on the broker" '[ "$(mosquitto_sub -h $MQTT_HOST -t $BASE/availability -C 1 -W 5)" = online ]'
