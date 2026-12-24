#!/bin/sh

APSSID=$1
echo $APSSID
APPw=$2
#APAuth=WPA2PSK
#APEncp=AES

if [ "$APPw" == "" ]; then
	echo "$0 <WiFi Password>";
	exit 0; 
fi

./vedams_wifi_sitesurvey.sh

sleep 5
#APCh=`cat /tmp/sitesurvey.tbl | grep "$APSSID" | grep "$APAuth/$APEncp" | awk '{print $1}'`
APCh=`cat /tmp/sitesurvey.tbl | grep "$APSSID" | awk '{print $1}'`              
APSec=`cat /tmp/sitesurvey.tbl | grep "$APSSID" | awk '{print $4}'` 



if [ "$APCh" == "" ]; then
	APCh=11;
fi
APAuth=`echo $APSec | cut -d \/ -f 1`                                           
APEncp=`echo $APSec | cut -d \/ -f 2`      


iwpriv apcli0 set ApCliEnable=0
iwpriv apcli0 set ApCliAuthMode=$APAuth
iwpriv apcli0 set ApCliEncrypType=$APEncp
iwpriv apcli0 set ApCliSsid="$APSSID"
iwpriv apcli0 set ApCliWPAPSK="$APPw"
iwpriv apcli0 set ApCliSsid="$APSSID"
iwpriv apcli0 set ApCliEnable=1
iwpriv apcli0 set Channel=$APCh

uci set wireless.@wifi-iface[2].ApCliAuthMode=$APAuth
uci set wireless.@wifi-iface[2].ApCliEncrypType=$APEncp
uci set wireless.@wifi-iface[2].ApCliSsid="$APSSID"
uci set wireless.@wifi-iface[2].ApCliWPAPSK="$APPw"
uci set wireless.@wifi-iface[2].Channel=$APCh
uci commit wireless

udhcpc -i apcli0 
GATEWAY=$(ip route list | sed -n -e "s/^default.*[[:space:]]\([[:digit:]]\+\.[[:digit:]]\+\.[[:digit:]]\+\.[[:digit:]]\+\).*/\1/p")

echo "nameserver $GATEWAY">/etc/resolve.conf
iwpriv apcli0 show connStatus

/etc/init.d/weavedConnectd stop
sleep 1
/etc/init.d/weavedConnectd start

