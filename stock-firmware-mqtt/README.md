# MQTT for the original firmware

Adds MQTT and Home Assistant discovery to a plug still running Weaved's OpenWrt 14.07, without flashing. The button and old web page keep working, and Home Assistant sees their changes within about a second.

You need the plug's root login (the built-in password is `password`) and an MQTT broker with a login for the plug.

1. Install `mosquitto-client-nossl`, `libmosquitto-nossl` and `libcares` for `ramips_24kec` from the [OpenWrt 14.07 package archive](https://archive.openwrt.org/barrier_breaker/14.07/ramips/rt305x/packages/).
2. Copy `usr/bin/plug-mqtt` and `etc/init.d/plug-mqtt` to the same paths on the plug and make both executable.
3. Copy `plug-mqtt.conf.example` to `/etc/plug-mqtt.conf`, fill it in, and run `chmod 600 /etc/plug-mqtt.conf`.
4. Run `/etc/init.d/plug-mqtt enable && /etc/init.d/plug-mqtt start`.

To remove it, stop and disable the service, then delete those three files. A factory reset also removes it.

**Turn off the dead cloud services** (optional): run `stop` and `disable` for `weavedSSH`, `weavedWeb` and `discovery` in `/etc/init.d/`. The Wi-Fi setup scripts can start them again, so also run `chmod -x /usr/bin/connectd /usr/bin/discovery`.

MQTT here is unencrypted, so keep it on your own network.
