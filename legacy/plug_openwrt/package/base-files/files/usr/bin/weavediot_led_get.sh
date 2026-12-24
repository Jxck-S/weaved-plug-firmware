#!/bin/sh 

. /lib/functions/weavediot.sh

weavediot_led_get $1 || true
