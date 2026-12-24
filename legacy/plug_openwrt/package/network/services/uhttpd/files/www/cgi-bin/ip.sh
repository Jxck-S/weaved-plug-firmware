#!/bin/sh

echo "Content-type: text/plain"
echo ""
val=`ifstatus client0 2>/dev/null|awk '/"address":/ {print $2}'|sed 's/[",]//g'`
if [ "$val" != "" ]
then
    echo $val
else
	val=`ifstatus lan 2>/dev/null|awk '/"address":/ {print $2}' | sed -n 1p | sed 's/[",]//g'`
	if [ "$val" != "" ]
	then
		echo $val
	fi
fi

