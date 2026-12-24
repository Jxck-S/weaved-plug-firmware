#!/bin/sh

decodeURIComponent() 
{
    local v=$1

    g_decodeURIComponent="`echo $v | sed 's/+/ /g;s/%/\\\\x/g' | xargs -0 printf '%b'`"
}

echo "Content-type: text/html"
echo ""

# Save the old internal field separator.
  OIFS="$IFS"

# Set the field separator to & and parse the QUERY_STRING at the ampersand.
  IFS="${IFS}&"
  set $QUERY_STRING
  Args="$*"
  IFS="$OIFS"

# Next parse the individual "name=value" tokens.

  ARGX=""
  ARGY=""

  for i in $Args ;do

#       Set the field separator to =
        IFS="${OIFS}="
        set $i
        IFS="${OIFS}"

	decodeURIComponent "$2"

        case $1 in
                # Don't allow "/" changed to " ". Prevent hacker problems.
                name) ARGX="$g_decodeURIComponent"
                       ;;
                # Filter for "/" not applied here
                password) ARGY="$g_decodeURIComponent"
                       ;;
	        enctype) ARGENC="$g_decodeURIComponent"
		       ;;
              
             
                *)     echo "<hr>Warning:"\
                            "<br>Unrecognized variable \'$1\' passed by FORM in QUERY_STRING.<hr>"
                       ;;

        esac
  done

#  echo 'Parsed Values:' 
#  echo $ARGX
#  echo $ARGY
#./vedams_wifi_connect_new.sh $ARGX $ARGY
if [ ! "$ARGX" ]
then
    exit -1
fi
if [ ! "$ARGY" ]
then
    ARGY="0"
fi
if [ ! "$ARGENC" ]
then
    ARGENC="none"
fi
./cgi-bin/uci_wifi_connect_static.sh "$ARGX" "$ARGY" "0" "0" "$ARGENC"


exit 0
