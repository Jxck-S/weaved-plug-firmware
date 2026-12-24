#!/bin/sh -e
# Copyright (C) 2013-2014 Gemtek Technology Co., Ltd.
# andrew_lin@gemteks.com
#
# It's a sample
# the script is only for develop test.


APSSID=$1

APPw=$2
NWIP=$3
GATEWAY=$4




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


ifconfig apcli0 $NWIP 2>/dev/null

route add default gw $GATEWAY 2>/dev/null
echo "nameserver $GATEWAY">/etc/resolv.conf
route -n 2>/dev/null
# wait a min...
# iwpriv apcli0 show connStatus

