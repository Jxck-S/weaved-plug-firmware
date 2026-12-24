uname -r; free; ps w; ls /sys/class/ieee80211 /sys/class/net; ip addr show wlan0; logread | grep -E 'plug|rror|fail' | tail -20; ls /etc/rc.d; cat /etc/plug/confirmed; df
exit 0
