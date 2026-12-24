#!/bin/sh

network="client0"

get_wireless_option()
{
    local idx=$1
    local opt=$2
    uci get wireless.@wifi-iface[$idx].$opt 1>/dev/null 2>/dev/null
}

is_wireless_option()
{
    local idx=$1
    local opt=$2
    local val=$3

    get_wireless_option $idx $opt || return 1

    # N.B. do not echo
    if [ `uci get wireless.@wifi-iface[$idx].$opt` = $val ]
    then
	return 0
    else
	return 1
    fi
}

echo "Content-type: text/plain"
echo ""


found=-1
idx=0
while [ 1 ]
do
    get_wireless_option $idx "network" || break
    is_wireless_option $idx "network" $network || {
	idx=$(($idx+1))
	continue
    }

    found=$idx
    break
done

if [ $found != -1 ]
then
    echo '"'`uci get wireless.@wifi-iface[$idx].ssid`'"'
else
    echo '""'
fi


