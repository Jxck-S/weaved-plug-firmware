#!/bin/sh -f
echo "Content-type: text/html"
echo ""

. /lib/functions/weavediot.sh

weavediot_led_get $WEAVEDIOT_RELAY


