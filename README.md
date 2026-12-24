# Weaved Smart Plug: modern firmware and source archive

<img src="images/blackloud-buzzi.jpg" alt="White smart plug with a black top, labelled Blackloud BUZZI" width="360">

*The Blackloud BUZZI, the same Gemtek-made plug that Weaved sold under its own name. Photo: [Excess Solutions](https://www.excesssolutions.com/listings/8214429-blackloud-buzzi-smart-wireless-switch-990-100-0292r).*

The Weaved Smart Plug is a 2015 Wi-Fi plug whose cloud service is gone. It is a version of the **Blackloud BUZZI**, made by **Gemtek**. This repo gives it a new life with current OpenWrt, **local MQTT that Home Assistant discovers by itself**, optional **Matter**, a small web page and a REST API. It also preserves Weaved's original source code, which is no longer on GitHub.

> **Status:** version 0.3.0 runs on one real plug. This is a hobby project. Flashing can leave the plug unusable, and the plug switches mains voltage: never open it or connect a serial adapter while it is in the wall.

![The original 2015 web page beside this project's web page, showing the switch and Wi-Fi screens](references/images/web-ui-old-vs-new.png)

*Left: Weaved's original page, run from its archived source with sample data. Right: this firmware, running in the emulator.*

## What's here

| Folder | Contents |
|---|---|
| [`firmware/`](firmware/) | The new firmware: OpenWrt 25.12.7, Linux 6.12, MQTT, web page, REST API, installer and tests |
| [`stock-firmware-mqtt/`](stock-firmware-mqtt/) | An MQTT add-on for the **original** firmware, with no flashing |
| [`legacy/`](legacy/) | Weaved's original 2015 source code, unmodified |
| [`images/`](images/) | Pictures of the plug, with credits |
| [`references/`](references/) | Every useful link we found, with notes and what is now offline |

## History

- **Yoics to Weaved.** Weaved, Inc. made software for reaching devices behind a home router. Its older name, Yoics, still appears inside the plug's programs.
- **2014: the hardware.** Taiwan's Gemtek made a smart plug that Blackloud Inc. of Fremont, California sold as the BUZZI. The FCC approved it in August 2014.
- **January 2015: the partnership.** [Weaved and Gemtek announced](https://www.businesswire.com/news/home/20150106005240/en/Weaved-and-Gemtek-Partner-to-Disrupt-the-Internet-of-Things-Supply-Chain) they were working together, and Weaved's website showed this plug under "Weaved + Gemtek".
- **2015: the Weaved plug.** Weaved offered its own version running OpenWrt 14.07 "Barrier Breaker" and published its source as `weaved/plug_openwrt`, encouraging owners to build their own images. On/off control over the internet went through Weaved's servers.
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
| USB | Micro USB port, used for a serial adapter in the 2015 videos |
| Infrared | The BUZZI manual lists an infrared transmitter, receiver and cable port. Not used by this firmware, and not checked on our plug |
| Serial console | 57600 baud, 3.3 V |

More in [`firmware/docs/BOOTLOADER.md`](firmware/docs/BOOTLOADER.md).

## Who made it, and which versions are open?

**The Weaved plug is a Gemtek plug, also sold as the Blackloud BUZZI** (model WSMM-109, FCC ID [2ACF3BUZZI](https://fccid.io/2ACF3BUZZI)).

| Version | Software | Open? |
|---|---|---|
| **Weaved Smart Plug** | OpenWrt 14.07 with Weaved's additions | **Yes.** SSH is on, the root password is `password`, and the source is in [`legacy/`](legacy/) |
| **Blackloud-labelled plug from Weaved** (as in the [2015 videos](https://www.youtube.com/watch?v=gn55MsqdcxE)) | The same Weaved firmware | **Yes** |
| **Blackloud BUZZI sold in shops** | Blackloud's own firmware, phone app and cloud account | **Unknown.** We found no source code, SSH access or teardown |

So the label doesn't tell you which one you have. The software does: the Weaved firmware uses the default address `192.168.252.1` and accepts SSH.

How we know:

- The [FCC label document for the BUZZI](https://web.archive.org/web/20250110101714/https://fccid.io/2ACF3BUZZI/Label/Label-Smpl-Label-Loc-2366700.pdf) is a Gemtek drawing.
- The Wi-Fi hardware address of our Weaved plug starts with `F8:35:DD`, which is registered to Gemtek.
- The plug in the 2015 videos says "Blackloud BUZZI" on the front, with a "Default IP" label matching the address in Weaved's source, and it is updated with an image built from that source.

### Does this firmware work on a shop-bought BUZZI?

**Untested, so don't assume it does.** Only one Weaved plug has been tested. The case and lights match, but we haven't confirmed that the shop version has the same circuit board, bootloader or flash layout. The installer also needs SSH, which Blackloud's own firmware may not offer.

**It is not a Kankun KK-SP3.** That plug also runs OpenWrt but uses an Atheros AR9331, and **this firmware will not run on it**. The Belkin WeMo Insight does use an RT5350, but it is a different board.

To check a BUZZI or a lookalike, log in over SSH and run these. They only read:

```sh
cat /proc/cpuinfo /proc/mtd
cat /sys/kernel/debug/gpio
dmesg | grep -iE 'spi|m25p|mtd|machine'
```

It is only a candidate if it has an RT5350, 32 MB RAM, 16 MB flash, the same pins **and** the same two-slot bootloader. The rollback was only worked out for this exact bootloader (SHA-256 of `/dev/mtd0ro`, 192 KB):

```
91a9eed2fb33fd89e074dcb0d8942a3ce6641b5da0ef156618994a6b0afb0c77
```

If yours differs, stop: the safety net may not exist, and **building the installer from your own backup does not make it safe**. If you have a BUZZI, please open an issue with that output (remove your Wi-Fi name, MAC address and any passwords first).

## Which one should I use?

- **Just want Home Assistant?** Use [`stock-firmware-mqtt/`](stock-firmware-mqtt/). It is the low-risk choice.
- **Want the web page, REST API and current software?** Read [`firmware/README.md`](firmware/README.md) in full first.

## Known limits

- The web page is plain HTTP and MQTT is unencrypted. Keep the plug on your home network and never expose it to the internet.
- A failed update rolls back to the original Weaved firmware, not to the previous version of this one.
- Not yet proven on the real plug: the physical button, joining the setup hotspot from a phone, a static IP, and turning back on after a power cut.

## Licence

This project is GPL-2.0, see [`LICENSE`](LICENSE). Files that state another licence keep it. The photo in `images/` belongs to its owner and is not covered by this licence, see [`images/README.md`](images/README.md). The archive in `legacy/` keeps its original terms, see [`legacy/README.md`](legacy/README.md). This project is not affiliated with Weaved, remote.it, Blackloud, Gemtek or OpenWrt.
