#!/bin/sh
# (C) 2008 openwrt.org

IP=$1
BASE=$2
WT3020=0
MR3040=0

if [ -n "$IP" ]
then
  true
else
  IP="192.168.252.111"
fi

if [ -n "$BASE" ]
then
  true
else
  BASE="temp"
fi

if [ -e /proc/cpuinfo ]
then
  WSM=`fgrep "Weaved SmartPlug" /proc/cpuinfo | wc -c`
fi

cd /tmp
if [ "$WSM" != 0 ]
then
  wget http://$IP/$BASE/openwrt-ramips-rt305x-weavedsmartplug-squashfs-sysupgrade.bin
fi

