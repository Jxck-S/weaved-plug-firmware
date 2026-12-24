#!/bin/sh

. /lib/functions/weavediot_gpio.sh


DNSCONFIGFILE=/etc/dnsmasq.conf
DNSMASQ=/etc/init.d/dnsmasq
DISCOVERY=/etc/init.d/discovery
WEAVED_SSH=/etc/init.d/weavedSSH
WEAVED_HTTP=/etc/init.d/weavedWeb


weavediot_dnsmasq_hosts_clr() {
    sed -i -e 's/address=.*//g' $DNSCONFIGFILE || true
}

weavediot_dnsmasq_hosts_set() {
    ip=`uci get network.lan.ipaddr`

    if [ `fgrep address= $DNSCONFIGFILE | wc -c` = 0 ]
    then
        echo "address=/.com/$ip" >> $DNSCONFIGFILE
    fi
}

weavediot_dnsmasq_service() {
    $DNSMASQ $1
}

weavediot_weaved_service() {
    $WEAVED_HTTP $1
    sleep 1
    $WEAVED_SSH $1
}

weavediot_discovery_service() {
    $DISCOVERY $1
}

weavediot_gpio_get_attr() {
    [ -f "/sys/class/gpio/gpio$1/$2" ] && cat /sys/class/gpio/gpio$1/$2
}

weavediot_gpio_set_attr() {
    [ -f "/sys/class/gpio/gpio$1/$2" ] && echo "$3" > "/sys/class/gpio/gpio$1/$2"
}

weavediot_gpio_defined() {
    [ -f "/sys/class/gpio/gpio$1" ] || return 1
}

weavediot_gpio_define() {
    [ "weavediot_gpio_defined $1" ] || return 1

    echo $1 > /sys/class/gpio/export
}

weavediot_gpio_direction() {
    [ "weavediot_gpio_defined $1" ] || return 1

    echo $2 > /sys/class/gpio/gpio$1/direction
}

weavediot_gpio_level() {
    [ "weavediot_gpio_defined $1" ] || return 1

    echo $2 > /sys/class/gpio/gpio$1/active_low
}

weavediot_gpio_on() {
    weavediot_gpio_set_attr $1 "value" 1
}

weavediot_gpio_off() {
    weavediot_gpio_set_attr $1 "value" 0
}

weavediot_gpio_get() {
    weavediot_gpio_get_attr $1 "value"
}

weavediot_led_on() {
    weavediot_gpio_on $1
}

weavediot_led_off() {
    weavediot_gpio_off $1
}

weavediot_led_get() {
    weavediot_gpio_get $1
}


weavediot_reboot() {
    /sbin/reboot || true
}

weavediot_relay_get() {
    weavediot_gpio_get $WEAVEDIOT_RELAY
}

weavediot_relay_on() {
    weavediot_gpio_on $WEAVEDIOT_RELAY
}

weavediot_relay_off() {
    weavediot_gpio_off $WEAVEDIOT_RELAY
}

weavediot_reset_factory() {
    /sbin/jffs2reset -y || true
    /sbin/reboot
}

