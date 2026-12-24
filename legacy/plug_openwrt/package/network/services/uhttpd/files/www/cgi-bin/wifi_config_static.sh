#!/bin/sh

decodeURIComponent() 
{
    local v=$1

    g_decodeURIComponent="`echo $v | sed 's/+/ /g;s/%/\\\\x/g' | xargs -0 printf '%b'`"
}


echo "Content-type: text/html"
echo ""

echo '<html>'
echo '<head>'
echo '<meta http-equiv="Content-Type" content="text/html; charset=UTF-8">'
echo '<title>Environment Variables</title>'
echo '</head>'
echo '<body>'
#echo 'Parse Variables:'

# Save the old internal field separator.
  OIFS="$IFS"

# Set the field separator to & and parse the QUERY_STRING at the ampersand.
  IFS="${IFS}&"
  set $QUERY_STRING
  Args="$*"
  IFS="$OIFS"

# Next parse the individual "name=value" tokens.

  SSID=""
  PASSWORD=""
  STATIC=""
  GATEWAY=""
  ENCTYPE=""
  for i in $Args ;do

#       Set the field separator to =
        IFS="${OIFS}="
        set $i
        IFS="${OIFS}"

	decodeURIComponent "$2"

        case $1 in
                # Don't allow "/" changed to " ". Prevent hacker problems.
                ssid) SSID="$g_decodeURIComponent"
                       ;;
                # Filter for "/" not applied here
                password) PASSWORD="$g_decodeURIComponent"
                       ;;
		enctype) ENCTYPE="$g_decodeURIComponent"
		       ;;
                static) STATIC="$g_decodeURIComponent"
                       ;;
                gateway) GATEWAY="$g_decodeURIComponent"
                       ;;
                *)     echo "<hr>Warning:"\
                            "<br>Unrecognized variable \'$1\' passed by FORM in QUERY_STRING.<hr>"
                       ;;

        esac
  done

# echo 'Parsed Values:' 
# echo '<br>'
# echo $SSID
# echo '<br>'
# echo $PASSWORD
# echo '<br>'
# echo $STATIC
# echo '<br>'
# echo $GATEWAY
if [ ! "$SSID" ]
then
    exit -1
fi
if [ ! "$PASSWORD" ]
then
    PASSWORD="0"
fi
if [ ! "$STATIC" ]
then
    STATIC="0"
fi
if [ ! "$GATEWAY" ]
then
    GATEWAY="0"
fi
if [ ! "$ENCTYPE" ]
then
    ENCTYPE="none"
fi
./cgi-bin/uci_wifi_connect_static.sh "$SSID" "$PASSWORD" "$STATIC" "$GATEWAY" "$ENCTYPE"

# echo '</body>'
# echo '</html>'

exit 0
