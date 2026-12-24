exec 2>&1; . /usr/sbin/plug-lib
up(){ cut -d. -f1 /proc/uptime; }
check(){ if eval "$2"; then echo "PASS [$(up)s] $1"; else echo "FAIL [$(up)s] $1"; fi; }
within(){ local e=$(( $(up)+$1 )) s=$(up); while [ $(up) -lt $e ]; do eval "$3" >/dev/null 2>&1 && { echo "PASS [$(up)s] $2 (took $(( $(up)-s ))s)"; return 0; }; sleep 1; done; echo "FAIL [$(up)s] $2 (gave up after $1s)"; logread | grep plug-net | tail -12; logread | tail -6; ps w | grep -E 'wpa|hostapd|udhcp|dnsmasq|plug' ; return 1; }
hotspot(){ pidof hostapd && ip addr show wlan0 | grep -q 192.168.252.1/24 && iw dev wlan0 info | grep -q 'type AP' && iw dev wlan0 info | grep -q WeavedPlug-Setup; }
online(){ iw dev wlan0 link | grep -q '^Connected' && ip addr show wlan0 | grep -q 'inet 10.99.0.'; }
ip link set eth0 up; ip addr add 10.0.2.15/24 dev eth0
router_up(){ # the "home" Wi-Fi on the second radio
 [ -d /sys/class/net/wlan1 ] || iw phy phy1 interface add wlan1 type managed
 printf 'interface=wlan1\ndriver=nl80211\nssid=Home Net\nhw_mode=g\nchannel=11\nwpa=2\nwpa_key_mgmt=WPA-PSK\nrsn_pairwise=CCMP\nwpa_passphrase=%s\n' "${1:-correct horse}" > /tmp/r.conf
 hostapd -B -P /tmp/r.pid /tmp/r.conf >/tmp/r.log || cat /tmp/r.log; ip addr add 10.99.0.1/24 dev wlan1 2>/dev/null
 dnsmasq -C /dev/null --port=0 --interface=wlan1 --bind-interfaces --except-interface=lo --dhcp-range=10.99.0.50,10.99.0.60,2m --dhcp-leasefile=/tmp/r.leases --pid-file=/tmp/rd.pid; }
router_down(){ kill $(cat /tmp/r.pid) $(cat /tmp/rd.pid); sleep 1; ip addr flush dev wlan1; ip link set wlan1 down; }
# api METHOD /path [body] [address]: calls the web API the way the web server does; uses a login when TOK is set
api(){ printf %s "$3" | env -i PATH="$PATH" REQUEST_METHOD=$1 PATH_INFO=$2 REMOTE_ADDR=${4:-10.99.0.5} HTTP_HOST=plug CONTENT_TYPE=application/json CONTENT_LENGTH=${#3} HTTP_COOKIE="${TOK:+plug=$TOK}" /www/api; }
login(){ TOK=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef; mkdir -p /tmp/plug-sess; echo $(( $(date +%s) + 9999 )) > /tmp/plug-sess/$(printf %s $TOK | sha256sum | cut -c1-64); }
nsrouter(){ # a home router with its own network stack, so its address is really remote
 dd if=/dev/sdc of=/tmp/newns 2>/dev/null; chmod 755 /tmp/newns; iw phy phy1 interface add wlan1 type managed 2>/dev/null
 cat > /tmp/rt.sh <<'R'
echo $$ > /tmp/rt.pid; while ! ip link show wlan1 >/dev/null 2>&1; do sleep 1; done; ip link set lo up
printf 'interface=wlan1\ndriver=nl80211\nssid=Home Net\nhw_mode=g\nchannel=11\nwpa=2\nwpa_key_mgmt=WPA-PSK\nrsn_pairwise=CCMP\nwpa_passphrase=correct horse\n' > /tmp/r.conf
hostapd -B /tmp/r.conf; ip addr add 10.99.0.1/24 dev wlan1
dnsmasq -C /dev/null --port=0 --interface=wlan1 --bind-interfaces --except-interface=lo --dhcp-range=10.99.0.50,10.99.0.60,2m --dhcp-leasefile=/tmp/r.leases --pid-file=/tmp/rd.pid
while :; do [ -e /tmp/rt.cmd ] && { sh /tmp/rt.cmd > /tmp/rt.new 2>&1; echo "rc=$?" >> /tmp/rt.new; rm /tmp/rt.cmd; mv /tmp/rt.new /tmp/rt.out; }; sleep 1; done
R
 /tmp/newns sh /tmp/rt.sh > /tmp/rt.log 2>&1 & sleep 1; iw phy phy1 set netns $(cat /tmp/rt.pid) || echo "FAIL cannot move the router radio"; }
inrouter(){ rm -f /tmp/rt.out; echo "$1" > /tmp/rt.cmd.n; mv /tmp/rt.cmd.n /tmp/rt.cmd; local i=0; while [ ! -e /tmp/rt.out ] && [ $i -lt 20 ]; do i=$((i+1)); sleep 1; done; cat /tmp/rt.out; }
short(){ printf 'JOIN_TIME=30\nVISIT_TIME=25\n' >> /etc/plug/test.conf; /etc/init.d/plug-net restart; }
state(){ cat /tmp/plug-net.state; }
ST='{"ssid":"Home Net","mode":"static","ip":"10.99.0.77","prefix":24,"gateway":"10.99.0.1"}'
