#!/bin/sh

. /usr/share/libubox/jshn.sh

# Return newline-separated list of SSIDs
ssid_list() {
        OIFS=$IFS
        IFS=

        list=`iw dev wlan0 scan | grep  SSID | awk '{print $2}'`
        echo $list

	IFS=$OIFS
}

# SSID list
# Text encoding: SSID\nenctype\n
ssid_enc_list() {
	IFS=

	# N.B. 'BSS:X:0' uniquely marks BSS line (must exist)
	#      'SSID:' marks SSID; handles empty SSID (must exist)
	#      encryption line is unmodified (optional)
        res=`iw dev wlan0 scan | \
                grep -E  -e ^BSS -e SSID: -e RSN: -e WPA: | \
                sed -r -e 's/^BSS.*/BSS:X:0/' |
                sed -r -e 's/[\t ]*SSID: (.*)/SSID:\1/' |
                sed -r -e 's/[\t ]*RSN:.*/WPA2/' |
                sed -r -e 's/[\t ]*WPA:.*/WPA/'`

        IFS='
'

        index=-1
        ssid=''
        enctype=''
	subindex=0
        for i in $res
        do
                if [ "$i" = "BSS:X:0" ]
                then
			[ $index = -1 ] || {
				echo "$ssid"
				echo "$enctype"
			}
                        index=$(($index+1))
                        subindex=0
                        ssid=''
                        enctype=''
                else
                        if [ $subindex = 0 ]
                        then
				ssid=${i##SSID:}
				subindex=$(($subindex+1))
                        elif [ "$enctype" != "WPA2" ]
                        then
                                enctype=$i
                        fi
                fi
        done
        echo "$ssid"
        echo "$enctype"
}

# SSID list
# JSON encoding: [ 1: {ssid: "", enctype: ""}, 2: ... ]
ssid_object_list() {
	IFS=

	# N.B. 'BSS:X:0' uniquely marks BSS line (must exist)
	#      'SSID:' marks SSID; handles empty SSID (must exist)
	#      encryption line is unmodified (optional)
        res=`iw dev wlan0 scan | \
                grep -E  -e ^BSS -e SSID: -e RSN: -e WPA: | \
                sed -r -e 's/^BSS.*/BSS:X:0/' |
                sed -r -e 's/[\t ]*SSID: (.*)/SSID:\1/' |
                sed -r -e 's/[\t ]*RSN:.*/WPA2/' |
                sed -r -e 's/[\t ]*WPA:.*/WPA/'`

        IFS='
'

        json_init
        index=-1
        ssid=''
        enctype=''
	subindex=0
        for i in $res
        do
                if [ "$i" = "BSS:X:0" ]
                then
			[ $index = -1 ] || {
                                json_add_object $index
                                json_add_string ssid "$ssid"
                                json_add_string enctype "$enctype"
                                json_close_object
			}
                        index=$(($index+1))
                        subindex=0
                        ssid=''
                        enctype=''
                else
                        if [ $subindex = 0 ]
                        then
				ssid=${i##SSID:}
				subindex=$(($subindex+1))
                        elif [ "$enctype" != "WPA2" ]
                        then
                                enctype=$i
                        fi
                fi
        done
        json_add_object $index
        json_add_string ssid "$ssid"
        json_add_string enctype "$enctype"
        json_close_object

        json_close_object
        MSG=`json_dump`
        echo $MSG
}


iwinfo_ssid() {
        OIFS=$IFS
        IFS=

	list=`iwinfo wlan0 scan | grep SSID | sed -r -e 's/(.*)"(.*)"(.*)/\2/'`
	echo $list
	IFS=$OFS
}

iwinfo_encryption() {
        OIFS=$IFS
        IFS=

	list=`iwinfo wlan0 scan | grep Encryption | sed -r -e 's/(.*)"(.*)"(.*)/\2/'`
	echo $list
	IFS=$OFS
}
	

echo "Content-type: application/json"
echo ""
ssid_object_list || exit 1
