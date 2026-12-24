#!/bin/sh
NOTIFY="/usr/bin/send_notification.sh"

. /lib/functions/weavediot.sh

weavediot_led_off $WEAVEDIOT_RELAY
weavediot_led_off $WEAVEDIOT_LED_BLUE2
if [ -s $NOTIFY ]
then
    sh $NOTIFY 0 "SmartPlug:Device is OFF" "ok"
fi
#curl -G -v "http://192.168.0.147:80/alljoyn_proxy_msg.php?msg=SmartPlug:Device%20turned%20OFF"
