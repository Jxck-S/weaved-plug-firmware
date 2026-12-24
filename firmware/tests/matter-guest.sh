# The plug joins a Wi-Fi network whose access point is bridged to the test container, so IPv6 and multicast really cross the Wi-Fi.
dd if=/dev/sdc of=/tmp/newns 2>/dev/null; chmod 755 /tmp/newns; iw phy phy1 interface add wlan1 type managed 2>/dev/null
cat > /tmp/rt.sh <<'R'
echo $$ > /tmp/rt.pid; while ! ip link show wlan1 >/dev/null 2>&1 || ! ip link show eth0 >/dev/null 2>&1; do sleep 1; done; ip link set lo up
ip link add br0 type bridge; ip link set eth0 up; ip link set eth0 master br0; ip link set br0 up; ip addr add 10.99.0.1/24 dev br0
printf 'interface=wlan1\nbridge=br0\ndriver=nl80211\nssid=Home Net\nhw_mode=g\nchannel=11\nwpa=2\nwpa_key_mgmt=WPA-PSK\nrsn_pairwise=CCMP\nwpa_passphrase=correct horse\n' > /tmp/r.conf
hostapd -B /tmp/r.conf
dnsmasq -C /dev/null --port=0 --interface=br0 --bind-interfaces --except-interface=lo --dhcp-range=10.99.0.50,10.99.0.50,1h --dhcp-leasefile=/tmp/r.leases --pid-file=/tmp/rd.pid
while :; do sleep 60; done
R
/tmp/newns sh /tmp/rt.sh > /tmp/rt.log 2>&1 & sleep 1; ip addr flush dev eth0; ip link set eth0 netns $(cat /tmp/rt.pid); iw phy phy1 set netns $(cat /tmp/rt.pid)
# The emulator forgets its settings when it restarts, the real plug keeps them in flash. Here /dev/sdd stands in for that.
if tar -tf /dev/sdd 2>/dev/null | grep -q matter-test; then
 for s in plug-net plug-matter plug-mqtt plug-web; do /etc/init.d/$s stop; done; rm -rf /etc/plug /tmp/plug-rest /tmp/plug-ap-request; tar -C / -xf /dev/sdd; echo "settings restored"; /etc/init.d/plug-relay start; /etc/init.d/plug-net start
fi
[ -e /etc/plug/matter-test ] || { touch /etc/plug/matter-test; sed -i 's/10.0.2.2/10.99.0.2/' /etc/plug/mqtt.conf; plug-setwifi "Home Net" "correct horse"; /etc/init.d/plug-net restart; }
within 60 "plug joined the Wi-Fi" online; cat /tmp/rt.log; echo GUESTREADY
# commands from the test, over MQTT
while :; do mosquitto_sub -h 10.99.0.2 -t t/cmd 2>/dev/null | while read -r c; do o=$(sh -c "$c" 2>&1); mosquitto_pub -h 10.99.0.2 -t t/out -m "$o
#END"; done; sleep 1; done
