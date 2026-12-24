#!/bin/sh

. /lib/functions/weavediot.sh

count=$1
while [ "$count" -gt 0 ]
do
    count=$(($count-1))
    sleep 1
done

count=100
while [ "$count" -gt 0 ]
do
    weavediot_led_on $WEAVEDIOT_LED_BLUE1
    weavediot_led_on $WEAVEDIOT_LED_BLUE2
    weavediot_led_on $WEAVEDIOT_LED_AMBER1
    sleep 1
    weavediot_led_off $WEAVEDIOT_LED_BLUE1
    weavediot_led_off $WEAVEDIOT_LED_BLUE2
    weavediot_led_off $WEAVEDIOT_LED_AMBER1
    sleep 1
done
