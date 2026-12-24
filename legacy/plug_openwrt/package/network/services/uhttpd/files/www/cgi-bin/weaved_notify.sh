#!/bin/sh

echo "Content-type: text/plain"
echo ""
echo "Sending notification"

. /usr/bin/weavediot_notify.sh $1 $2
