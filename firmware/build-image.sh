#!/bin/bash
# build-image.sh plug|emu : runs inside the plugbuild container. Output: /w/out/<kind>/
set -e
KIND=$1; O=/w/out/$KIND; rm -rf $O; mkdir -p $O
PK="uhttpd ucode ucode-mod-fs ucode-mod-digest wpad-mini iw dnsmasq mosquitto-client-nossl uboot-envtools -firewall4 -nftables -kmod-nft-offload -odhcp6c -odhcpd-ipv6only -ppp -ppp-mod-pppoe -wpad-basic-mbedtls -procd-ujail -ca-bundle -libustream-mbedtls -uclient-fetch -apk-mbedtls"
FF=$(mktemp -d); cp -a /p/files/. $FF/; install -m 755 /p/out/matter/plug-matter $FF/usr/sbin/plug-matter
if [ $KIND = plug ]; then
	IB=/w/ib; PROFILE=weaved_smartplug; PK="$PK kmod-rt2800-soc kmod-leds-gpio kmod-gpio-button-hotplug"
	cp -a /p/private/files/. $FF/
	R=$IB/target/linux/ramips/image/rt305x.mk; K=$(ls -d $IB/build_dir/target-*/linux-ramips_rt305x)
	INC=$(ls -d /w/sdk/build_dir/target-*/linux-*/linux-6.12*/include); D=$K/image-rt5350_weaved_smartplug.dtb
	cpp -nostdinc -x assembler-with-cpp -undef -D__DTS__ -I/o/target/linux/ramips/dts -I$INC -o $O/t.dts /p/board/rt5350_weaved_smartplug.dts
	dtc -q -I dts -O dtb -o $D $O/t.dts; cp $D $O/weaved.dtb
	KEEP=$O WDT=1 bash /p/build-kernel.sh $D $K/weaved_smartplug-kernel.bin; cp $K/weaved_smartplug-kernel.bin $O/kernel.uimage
	grep -q Device/weaved_smartplug $R || cat >> $R <<'M'

define Device/weaved_smartplug
  $(Device/uimage-lzma-loader)
  SOC := rt5350
  IMAGE_SIZE := 8320k
  DEVICE_VENDOR := Weaved
  DEVICE_MODEL := Smart Plug
endef
TARGET_DEVICES += weaved_smartplug
M
	grep -q DEVICE_weaved_smartplug $IB/.targetinfo || { python3 - $IB/.targetinfo <<'Y'
import sys,re
p=sys.argv[1]; t=open(p).read(); a=t.index('Target-Profile: DEVICE_omnima_miniembplug\n'); b=t.index('Target-Profile: DEVICE_',a+20); s=t[a:b]
s=s.replace('omnima,miniembplug miniembplug','weaved,smartplug').replace('omnima_miniembplug','weaved_smartplug').replace('Omnima MiniEMBPlug','Weaved Smart Plug')
open(p,'w').write(t[:a]+s+t[a:])
Y
	rm -f $IB/.profiles.mk; }
	grep -q weaved_smartplug $IB/.config || echo 'CONFIG_TARGET_DEVICE_ramips_rt305x_DEVICE_weaved_smartplug=y' >> $IB/.config
else
	IB=/w/mib; PROFILE=Default; PK="$PK kmod-mac80211-hwsim kmod-block2mtd kmod-mtdram -mkf2fs -e2fsprogs"; cp -a /t/emu-files/. $FF/
fi
chown -R 0:0 $FF; chmod 755 $FF $FF/etc $FF/usr $FF/usr/sbin $FF/lib; find $FF -type d -exec chmod 755 {} +
cd $IB; make image PROFILE=$PROFILE PACKAGES="$PK" FILES=$FF DISABLED_SERVICES="plug-web plug-mqtt plug-matter sysntpd urngd uhttpd wpad dnsmasq network cron gpio_switch packet_steering" BIN_DIR=$O/bin >$O/build.log 2>&1 || { tail -40 $O/build.log; exit 1; }
R=$(ls -d $IB/build_dir/target-*/root-*); qemu-mipsel -L $R $R/usr/bin/ucode -c -o /dev/null $R/www/api || { echo "www/api has a syntax error"; rm -rf $O/bin; exit 1; }
for f in $R/usr/sbin/plug-*; do [ "$(head -c 2 $f)" != '#!' ] || sh -n $f; done
cp $O/bin/*.manifest $O/manifest 2>/dev/null || true; ls -la $O $O/bin
