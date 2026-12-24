# Weaved Smart Plug: modern firmware and source archive

The Weaved Smart Plug is a 2015 Wi-Fi plug whose cloud service is gone. This repo gives it a new life with current OpenWrt, **local MQTT that Home Assistant discovers by itself**, a small web page and a REST API. It also preserves Weaved's original source code, which is no longer on GitHub.

> **Status:** version 0.2.2 runs on one real plug. This is a hobby project. Flashing can leave the plug unusable, and the plug switches mains voltage: never open it or connect a serial adapter while it is in the wall.

![The original 2015 web page beside this project's web page, showing the switch and Wi-Fi screens](references/images/web-ui-old-vs-new.png)

*Left: Weaved's original page, run from its archived source with sample data. Right: this firmware, running in the emulator.*

## What's here

| Folder | Contents |
|---|---|
| [`firmware/`](firmware/) | The new firmware: OpenWrt 25.12.7, Linux 6.12, MQTT, web page, REST API, installer and tests |
| [`stock-firmware-mqtt/`](stock-firmware-mqtt/) | An MQTT add-on for the **original** firmware, with no flashing |
| [`legacy/`](legacy/) | Weaved's original 2015 source code, unmodified |
| [`references/`](references/) | Every useful link we found, with notes and what is now offline |

## History

- **Yoics to Weaved.** Weaved, Inc. made software for reaching devices behind a home router. Its older name, Yoics, still appears inside the plug's programs.
- **2015: the plug.** Weaved sold a smart plug running OpenWrt 14.07 "Barrier Breaker" and published its source as `weaved/plug_openwrt`, encouraging owners to build their own images. On/off control over the internet went through Weaved's servers.
- **Weaved to remote.it.** The company became remot3.it and then [remote.it](https://remote.it/about), which still exists.
- **Today.** The plug's servers (`api.weaved.com`, `developer.weaved.com`) no longer answer and the GitHub repo returns 404 (checked December 2026). The plug still works on a local network, but its remote access does not.

### Why replace the original firmware

| | Original | This firmware |
|---|---|---|
| OpenWrt | 14.07 (2014) | 25.12.7 |
| Linux kernel | 3.10.49 | 6.12.122 |
| Control | Web scripts with no login, Weaved cloud | MQTT, web page with login, REST API with keys |
| Home Assistant | Manual REST setup and polling | Automatic MQTT discovery, instant updates |
| Root password | `password`, built into every plug | Your own, plus an SSH key |
| Cloud | Connection programs start at boot | None |

## Hardware

| | |
|---|---|
| Chip | Ralink (MediaTek) RT5350F, MIPS 24KEc, 2.4 GHz Wi-Fi b/g/n |
| Memory | 32 MB RAM, 16 MB SPI flash (MX25L12805D) |
| Relay | GPIO 18, high = on |
| LEDs | Blue on GPIO 0 and 2, amber on GPIO 19, all active low |
| Button | GPIO 17, active low |
| Bootloader | U-Boot 1.1.3 (Ralink, April 2012) with two firmware slots and a try-once rollback |
| Serial console | 57600 baud, 3.3 V |

More in [`firmware/docs/BOOTLOADER.md`](firmware/docs/BOOTLOADER.md).

## Does this work on the generic version of the plug?

**Unknown, and don't assume so.** Only a Weaved-branded plug has been tested.

- The parts are generic: a common Ralink chip, Ralink's own bootloader and standard OpenWrt. Its flash layout closely matches the [Omnima MiniEMBPlug](https://github.com/openwrt/openwrt/blob/openwrt-25.12/target/linux/ramips/dts/rt5350_omnima_miniembplug.dts), a small RT5350 board OpenWrt supports, but the pins and flash size differ.
- Weaved probably bought the hardware from another manufacturer, but we found no name in the source or bootloader, and no confirmed unbranded twin.
- **It is not a Kankun KK-SP3.** That plug looks similar and also runs OpenWrt, but uses an Atheros AR9331. **This firmware will not run on it.** The Belkin WeMo Insight does use an RT5350, but it is a different board.

To check a lookalike, log in over SSH and run these. They only read:

```sh
cat /proc/cpuinfo /proc/mtd
cat /sys/kernel/debug/gpio
dmesg | grep -iE 'spi|m25p|mtd|machine'
```

It is only a candidate if it has an RT5350, 32 MB RAM, 16 MB flash, the same pins **and** the same two-slot bootloader. The rollback was only worked out for this exact bootloader (SHA-256 of `/dev/mtd0ro`, 192 KB):

```
91a9eed2fb33fd89e074dcb0d8942a3ce6641b5da0ef156618994a6b0afb0c77
```

If yours differs, stop: the safety net may not exist, and **building the installer from your own backup does not make it safe**. If you have a lookalike, please open an issue with that output (remove your Wi-Fi name, MAC address and any passwords first).

## Which one should I use?

- **Just want Home Assistant?** Use [`stock-firmware-mqtt/`](stock-firmware-mqtt/). It is the low-risk choice.
- **Want the web page, REST API and current software?** Read [`firmware/README.md`](firmware/README.md) in full first.

## Known limits

- The web page is plain HTTP and MQTT is unencrypted. Keep the plug on your home network and never expose it to the internet.
- A failed update rolls back to the original Weaved firmware, not to the previous version of this one.
- Not yet proven on the real plug: the physical button, joining the setup hotspot from a phone, a static IP, and turning back on after a power cut.

## Licence

This project is GPL-2.0, see [`LICENSE`](LICENSE). Files that state another licence keep it. The archive in `legacy/` keeps its original terms, see [`legacy/README.md`](legacy/README.md). This project is not affiliated with Weaved, remote.it or OpenWrt.
