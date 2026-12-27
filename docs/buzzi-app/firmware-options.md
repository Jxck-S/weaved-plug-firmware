# Getting our firmware onto a shop-bought BUZZI

**Status: not tried.** We have no BUZZI test unit and no copy of Blackloud's firmware. Our Weaved plug's flash backup was checked: its second slot held only Weaved's settings, nothing from Blackloud.

## What an update looks like

1. The app sends `check_firmware`. The plug replies with `version`, and `new_version` if there is one.
2. The app sends `upgrade_firmware` with that version number.
3. The plug downloads and installs it (**inferred**, since the app never handles a file).
4. The plug reports `fw_upgrade_result`.

**Unknown:** the download address, whether it uses HTTPS, the file format, and whether the file must be signed.

## Options

| | Option | Open the plug? | Chance | What could stop it |
|---|---|---|---|---|
| 1 | Serial header and bootloader | Yes | Best | Different bootloader or no header |
| 2 | Stand-in cloud server | No | Plausible | Signed firmware, or the plug checks certificates |
| 3 | Open SSH, Telnet or web page | No | Unknown, quick to check | Nothing listening |
| 4 | Bug in a local command | No | Unknown | Needs the plug's firmware to look for one |
| 5 | Read and write the flash chip directly | Yes | Good fallback | Slow, needs a clip and programmer |

### 1. Serial

The Weaved plug's U-Boot 1.1.3 has menu entries to load firmware over TFTP and a bootloader over serial, at 57600 baud. A BUZZI probably has the same one, but that is **inferred**. See [BOOTLOADER.md](../../firmware/docs/BOOTLOADER.md).

### 2. Stand-in cloud

On an isolated network, local DNS sends the plug's cloud names to our own server. It looks promising because the app's native library never checks certificates, and that library also contains the plug-side calls. **We don't know that the plug uses the same library or settings.**

It would need to imitate device login, the service list, probably MQTT, and the update reply. Only a capture or the plug's firmware can show the last one.

### 3. Open services

Scan the plug's ports on its hotspot and on the test network. The app never uses SSH, Telnet or a web page on the plug, so there is no sign of one either way.

### 4. Local commands

Commands carrying text, such as `connect_wifi`, are the ones to review once we have the plug's firmware. Don't guess on a live plug: a bad value could leave it unable to join Wi-Fi.

## Test plan

Buy one or two before any bulk order.

**With the case closed**
1. Set up a Wi-Fi network with no internet access, and log DNS and all traffic.
2. Photograph the label. Note the model and FCC ID.
3. Turn the plug on and scan its hotspot for open ports.
4. Join it to the test network. Record its SSDP messages, DNS lookups and connections.
5. Send only read commands: `get_dev_info`, `check_firmware`, `get_status`.

**With the case open**

> **Mains danger.** Unplug it from the wall first and leave it for a few minutes. Never connect a serial adapter while the plug is on mains power: its low-voltage side may not be isolated. Power the board from a separate low-voltage supply.

6. Compare the board with ours: RT5350, 32 MB RAM, 16 MB flash.
7. Find the serial pins and record the boot messages. Don't pick a menu entry that writes.
8. Copy the **whole** flash twice and check that both copies match. Keep the copy private, because it holds the Wi-Fi calibration and any keys.
9. Compare the bootloader's SHA-256 with the one in the main [README](../../README.md).
10. Search the copy for the update address, file format, signature checks and certificate settings.

**Then decide**

| Result | Next step |
|---|---|
| Same bootloader, updates not signed | Build a stand-in server, so other plugs stay closed |
| Same bootloader, updates signed | Serial, one plug at a time |
| Different bootloader or chip | Stop. Our images and rollback are not safe on it |

Don't write anything until step 8 is done. Never copy one plug's `factory` partition to another.
