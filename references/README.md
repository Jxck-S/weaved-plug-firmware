# References

Links checked on 2026-12-24. "Archived" means the original is gone. Videos and forum posts are linked, not copied, because they belong to their authors.

## The Weaved plug

| Link | What it is |
|---|---|
| [Instructables: Weaved Smart Plug](https://www.instructables.com/Weaved-Smart-Plug/) | Owner's guide to setup and custom images |
| [Video 1: Config and Review](https://www.youtube.com/watch?v=NpwAW4u-uH8) | Setup walkthrough by misperry |
| [Video 2: Customizing with USB](https://www.youtube.com/watch?v=gn55MsqdcxE) | Building a custom image with USB serial support |
| [Weaved's GitHub repo, archived](https://web.archive.org/web/20180611013759/https://github.com/weaved/plug_openwrt) | The README as it was in 2018 |
| [Source at Software Heritage](https://archive.softwareheritage.org/swh:1:dir:9766789edc5bff3d5a192e98ae2dab47a72baff7) | Where the copy in `legacy/` came from |
| [Forum: building and loading an image, archived](https://web.archive.org/web/2016/http://forum.weaved.com/t/building-and-loading-the-openwrt-image-for-the-smart-plug/397) | Weaved's own build guide |
| [Forum: getting started, archived](https://web.archive.org/web/2016/http://forum.weaved.com/t/getting-started-with-the-weaved-smart-plug-and-openwrt/495) | First steps with OpenWrt on the plug |
| [Forum: Wi-Fi trouble, archived](https://web.archive.org/web/2016/http://forum.weaved.com/t/trouble-getting-plug-connected-to-wifi-solved/510) | Fixing Wi-Fi setup |
| [Plug instructions, archived](https://web.archive.org/web/2016/https://developer.weaved.com/portal/members/plug_instructions.php) | Weaved developer portal |
| [Upgrade instructions, archived](https://web.archive.org/web/2016/https://developer.weaved.com/portal/members/plug_upgrade_instructions.php) | Old flashing method. Don't use it with this firmware |

## The original hardware: Blackloud BUZZI

| Link | What it is |
|---|---|
| [FCC ID 2ACF3BUZZI](https://fccid.io/2ACF3BUZZI) | August 2014 filing, with [outside photos](https://fccid.io/2ACF3BUZZI/External-Photos/Ext-pho-2366696) and [**inside photos**](https://fccid.io/2ACF3BUZZI/Internal-Photos/Int-pho-2366697). Opens in a browser only |
| [FCC label document, archived](https://web.archive.org/web/20250110101714/https://fccid.io/2ACF3BUZZI/Label/Label-Smpl-Label-Loc-2366700.pdf) | A Gemtek drawing: model WSMM-109, 100-120 V, 15 A |
| [BUZZI user manual, archived](https://web.archive.org/web/20150226015120/http://www.blackloud.com:80/BUZZI_UM.pdf) | Buttons, lights, infrared and the original app |
| [BUZZI quick guide, archived](https://web.archive.org/web/20150513043142/http://www.blackloud.com:80/content/BUZZI_QG.pdf) | Short setup guide |
| [BUZZI product page, archived](https://web.archive.org/web/20150323214252/http://www.blackloud.com:80/buzzi) | Blackloud's shop page, March 2015 |
| [BUZZI launch announcement](https://www.prweb.com/releases/2015/01/prweb12440018.htm) | January 2015 |
| [Weaved and Gemtek announcement](https://www.businesswire.com/news/home/20150106005240/en/Weaved-and-Gemtek-Partner-to-Disrupt-the-Internet-of-Things-Supply-Chain) | January 2015. Also covered by [VentureBeat](https://venturebeat.com/mobile/weaved-and-gemtek-partner-to-disrupt-the-internet-of-things-supply-chain) and [EE Times](https://www.eetimes.com/ces-iot-modules-quicken-innovation/) |
| [Weaved + Gemtek banner, archived](https://web.archive.org/web/20150414183633/http://www.weaved.com/wp-content/uploads/2015/01/IoT-Devices-860_340-Logos.png) | Shows the plug with Weaved branding |

## The company

- [remote.it: about](https://remote.it/about) and [patents](https://remote.it/legal/patents)
- [TechCrunch, 2014: Weaved Hauls Your Raspberry Pi Projects Online](https://techcrunch.com/2014/11/24/weaved-hauls-your-raspberry-pi-projects-online/)
- [Weaved product page, archived](https://web.archive.org/web/2016/http://www.weaved.com/hardware-iot-kits)

## Similar plugs (different hardware)

| Link | Why it's here |
|---|---|
| [CNX Software: Kankun KK-SP3](https://www.cnx-software.com/2014/07/28/kankun-kk-sp3-wi-fi-smart-socket-hacked-based-on-atheros-ar9331-running-openwrt/) | Atheros AR9331, so not the same plug |
| [Hackaday: Hacking a $20 WiFi Smart Plug](https://hackaday.com/2014/11/13/hacking-a-20-wifi-smart-plug/) | Kankun |
| [Anites: Hacking the Kankun](http://www.anites.com/2015/01/hacking-kankun-smart-wifi-plug.html) | Kankun |
| [Kankun OpenWrt upgrade](https://adrian.siemieniak.net/portal/kankun-smart-plug-openwrt-upgrade/) | Kankun |
| [Exploiting the vulnerable Kankun](https://iotmyway.wordpress.com/2018/07/01/exploiting-the-vulnerable-kankun-smart-plug/) | Kankun security |
| [Kankun with an ESP8266](http://benlo.com/esp8266/KankunSmartPlug.html) | Kankun |
| [yurt-page/Kankun_KK-SP3](https://github.com/yurt-page/Kankun_KK-SP3) | Kankun |
| [Mainline OpenWrt on a WeMo Insight](https://svenschwermer.de/wemo) | Another RT5350 plug, but a different board |

## OpenWrt and the RT5350

- [OpenWrt 25.12.7 for rt305x](https://downloads.openwrt.org/releases/25.12.7/targets/ramips/rt305x/): the base of the new firmware
- [Omnima MiniEMBPlug board file](https://github.com/openwrt/openwrt/blob/openwrt-25.12/target/linux/ramips/dts/rt5350_omnima_miniembplug.dts): the closest supported board
- [rt305x image definitions](https://github.com/openwrt/openwrt/blob/openwrt-25.12/target/linux/ramips/image/rt305x.mk)
- [Linux rt2880 watchdog driver](https://github.com/gregkh/linux/blob/v6.12/drivers/watchdog/rt2880_wdt.c)
- [procd source: `sysupgrade.c`, `watchdog.c`, `upgraded/`](https://github.com/openwrt/procd): how updates and the watchdog behave
- [OpenWrt's 4 MB flash / 32 MB RAM warning](https://openwrt.org/supported_devices/432_warning) and [devices with 32 MB RAM](https://openwrt.org/tag/32ram)
- [OpenWrt 14.07 malta builds](https://archive.openwrt.org/barrier_breaker/14.07/malta/le/): used to emulate the old kernel
- [Home Assistant MQTT integration](https://www.home-assistant.io/integrations/mqtt/)

## Side question: could the plug speak Zigbee?

No. Its radio is a fixed Wi-Fi design, unlike the software-defined tricks shown on newer chips:

- [ESP-SDR on the ESP32-S3](https://esp32.co.uk/esp-sdr-zephyr-esp32-s3-transmit-support/)
- [NoModem: LTE on an ESP32-S3](https://fosspost.org/news/nomodem-open-source-project-brings-lte-to-a-5-esp32-s3-without-a-modem-chip-or-sim-card/)

## Gone, with no copy found

- `api.weaved.com/downloads/smartplug/20150501/plug-upgrade.bin`: server offline. Weaved's source includes a prebuilt image with the same file name in `bin/ramips/`; we could not check that it is identical.
- `mediafire.com/download/1cuakaw7c2lwl6c/Weaved_Smart_Plug_Code.zip`: the code from the videos, 404
- `github.com/weaved/plug_openwrt` and copies by `huuhoa` and `xiaoliuxing520`: 404
