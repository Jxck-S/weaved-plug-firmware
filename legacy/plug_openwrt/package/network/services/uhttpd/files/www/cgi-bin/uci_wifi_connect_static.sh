#!/bin/sh -e

. /lib/functions/weavediot.sh

# Input arguments
SSID=$1
PWD=$2
NWIP=$3
GATEWAY=$4
ENCTYPE=$5

# Globals, used by functions
gval=""
gdev="/dev/null"

# Defaults
default_network_iface="client0"
default_encryption="none"
default_netmask="255.255.255.0"

check_args()
{
    if [ "$SSID" == "" ]
    then
	echo "$0 <WiFi SSID is required>"
	exit 0
    elif [ "${#SSID}" -gt 32 ]
    then
	echo "$0 <WiFi SSID length must be less than or equal to 32 characters>"
	exit 0
    fi

    if [ ! "$PWD" ]
    then
	PWD=-1
    fi

    if [ ! $NWIP ] || [ "$NWIP" = 0 ]
    then
	NWIP=-1
    fi
    if [ ! $GATEWAY ] || [ "$GATEWAY" = 0 ]
    then
	GATEWAY=-1
    fi
    if [ $NWIP != -1 ]
    then
	if [ $GATEWAY == -1 ]
	then
	    echo "$0 <Static IP requires gateway IP>"
	    exit 0
	fi
    fi
    if [ ! "$ENCTYPE" ]
    then
	ENCTYPE=$default_encryption
    elif [ $ENCTYPE = -1 ]
    then
	ENCTYPE=$default_encryption
    elif [ $ENCTYPE = "None" ]
    then
	ENCTYPE="none"
    elif [ $ENCTYPE = "none" ]
    then
	true
    elif [ $ENCTYPE = "WPA" ]
    then
	ENCYTPE="psk"
    elif [ $ENCTYPE = "WPA2" ]
    then
	ENCTYPE="psk2"
    else
	ENCTYPE=$default_encryption
    fi
    if [ "$PWD" = -1 ] && [ "$ENCTYPE" != "none" ]
    then
	echo "$0 <Wifi password is required>"
    fi
}

# Network config
set_network_interface()
{
    local val=$1
    # N.B. no echo
    uci set network.$val=interface 1>$gdev 2>$gdev
}

get_network_interface()
{
    local val=$1
    gval=`uci get network.$val 2>$gdev`
}

delete_network_option() 
{
    local iface=$1
    local opt=$2
    uci delete network.$iface.$opt 2>$gdev
}

set_network_option()
{
    local iface=$1
    local opt=$2
    local val=$3
    uci set network.$iface.$opt=$val 1>$gdev 2>$gdev
}

# Wireless config
get_wireless_sect()
{
    local idx=$1
    gval=`uci get wireless.@wifi-iface[$idx] 2>$gdev`
}

get_wireless_sect_nonempty()
{
    local idx=$1
    get_wireless_sect $idx || return 1
    get_wireless_option $idx "network" || return 1
}

get_wireless_option()
{
    local idx=$1
    local opt=$2
    gval=`uci get wireless.@wifi-iface[$idx].$opt 2>$gdev`
}



is_wireless_option()
{
    local idx=$1
    local opt=$2
    local val=$3

    get_wireless_option $idx $opt || return 1
    if [ $gval = $val ]
    then
	return 0
    else
	return 1
    fi
}


# Wireless connections
is_wireless_connection()
{
    local ssid
    local found
    local dev

    found=-1
    for dev in wlan0 wlan0-1 wlan0-2 wlan0-3
    do
	is_iwdev_managed $dev || continue

	found=$dev
	break
    done

    # Check if managed device exists
    if [ $found != -1 ]
    then
	# Check if connected
	val=$(iw dev $found link | fgrep 'SSID')
	if [ "$val" != "" ]
	then
	    return 0
	else
	    return 1
	fi
    else
	return 1
    fi
}

test_wireless_connection() {
    local ssid=$1


    for i in 1 2 3 4 5
    do
	is_wireless_connection $ssid || return 1
	sleep 2
    done
}

# Wireless management
add_wireless_network()
{
    local idx=$1
    local ssid=$2
    local mode=$3
    local encryp=$4
    local key=$5
    local nwip=$6
    local gw=$7
    local nmask=$8

    uci set wireless.@wifi-iface[$idx].device=radio0
    uci set wireless.@wifi-iface[$idx].ssid="$ssid"
    uci set wireless.@wifi-iface[$idx].mode="$mode"
    uci set wireless.@wifi-iface[$idx].encryption="$encryp"
    uci set wireless.@wifi-iface[$idx].network="$default_network_iface"
    if [ "$encryp" != 'none' ]
    then
	uci set wireless.@wifi-iface[$idx].key="$key"
    fi

    set_network_interface "$default_network_iface"

    if [ "$nwip" != -1 ]
    then
	set_network_option $default_network_iface "proto" "static"
	set_network_option $default_network_iface "ipaddr" "$nwip"
	set_network_option $default_network_iface "netmask" "$nmask"
	set_network_option $default_network_iface "dns" "$gw"
	set_network_option $default_network_iface "gateway" "$gw"
    else
	set_network_option $default_network_iface "proto" "dhcp"
	# N.B. failure to delete option will be ignored
	delete_network_option $default_network_iface "ipaddr" || true
	delete_network_option $default_network_iface "netmask" || true
	# DHCP auto-assigns these
	delete_network_option $default_network_iface "dns" || true
	delete_network_option $default_network_iface "gateway" || true
    fi

    uci commit
}

delete_wireless_network()
{
    local idx=$1

    uci delete wireless.@wifi-iface[$idx]
    # N.B. failure to delete option will be ignored
    delete_network_option $default_network_iface "ipaddr" || true
    delete_network_option $default_network_iface "netmask" || true
    uci commit
}

# N.B. all wireless interfaces must work or device will brick
validate_wireless_network() {

    # Disable Soft AP
    [ $(uci get wireless.@wifi-iface[0].network) = 'lan' ] && {
	$(uci set wireless.@wifi-iface[0].disabled=1)
	uci commit
    }

    /etc/init.d/network reload
    sleep 15

    # Test new wireless connection
    test_wireless_connection $SSID || {
	# New wireless connection failed, so remove it
	delete_wireless_network $found
	
	# Re-enable Soft AP
	[ $(uci get wireless.@wifi-iface[0].network) = 'lan' ] && {
	    $(uci set wireless.@wifi-iface[0].disabled=0)
	    uci commit
	}

	wifi down
	sleep 3
	wifi up
	return 1
    }

    # Let scripts finish
    sleep 10

    # New wireless connection successful
    # Remove local DNS wildcard mapping
    weavediot_dnsmasq_hosts_clr || true
    weavediot_dnsmasq_service "stop"
    sleep 1
    weavediot_dnsmasq_service "start"

    sleep 6
logger "finished restart dnsmaq, let restart weaved"

    #restart Weaved                                          
    weavediot_weaved_service "stop"
    sleep 1
    weavediot_weaved_service "start"

    sleep 1
logger "finished restart weaved, let restart discovery"

    #restart Discovery    
    weavediot_discovery_service "stop"
    sleep 1
    weavediot_discovery_service "start"
}


# iw    
is_iwdev_managed()
{
    local dev=$1
    local found
    local val

    found=-1
    OIFS=$IFS
    IFS='
'
    val=$(iw dev $dev info)
    for line in $val
    do
	case $line in
	    *managed*)  found=1;   ;;
        esac
        if [ $found = 1 ]
        then
	    break
        fi
    done
    IFS=$OIFS
    if [ $found = 1 ]
    then
	return 0
    else
	return 1
    fi
}




#
#
check_args || exit 0

# Remove all empty or "managed" (client) wireless sections
# This handles mis-typed SSIDs
# N.B. section index lowered by 1 after delete
idx=0
while [ 1 ]
do
    get_wireless_sect $idx || break

    get_wireless_sect_nonempty $idx || {
	delete_wireless_network $idx
	continue
    }
    is_wireless_option $idx "mode" "sta" || {
	idx=$(($idx+1))
	continue
    }

    delete_wireless_network $idx
done


# Add new wireless section
uci add wireless wifi-iface 1>$gdev 2>$gdev

# Get wireless section index
found=-1
idx=0
while [ 1 ]
do
    get_wireless_sect $idx || break
    get_wireless_sect_nonempty $idx || {
	found=$idx
	break
    }

    idx=$(($idx+1))
done

# Add wireless section parameters
if [ $found != -1 ]
then
    add_wireless_network $found "$SSID" "sta" "$ENCTYPE" "$PWD" "$NWIP" "$GATEWAY" "$default_netmask"

    validate_wireless_network &


#    /etc/init.d/weavedConnectd stop
#    sleep 1
#    /etc/init.d/weavedConnectd start

fi





