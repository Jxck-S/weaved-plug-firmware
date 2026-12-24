# The new firmware

OpenWrt 25.12.7, stripped down for 32 MB of RAM. Current version: 0.3.0.

- **MQTT** with Home Assistant discovery and online/offline status
- **Web page** for phone and desktop: switch, Wi-Fi (DHCP or static IP), MQTT, API keys, login, updates and log
- **REST API** with switch-only or full-access keys, see [`docs/WEB.md`](docs/WEB.md)
- **Matter** over Wi-Fi, off by default, see [`docs/MATTER.md`](docs/MATTER.md)
- **Setup hotspot** `WeavedPlug-Setup` when Wi-Fi fails for about 3 minutes
- **Button:** tap to switch, hold 5 s for the hotspot, 15 s to reset settings (keeps Wi-Fi)
- **Rollback:** new firmware runs as a 15-minute trial. If you don't keep it, the original Weaved firmware returns

```sh
curl -H 'Authorization: Bearer plug_YOUR_KEY' http://PLUG_IP/api/switch
```

## Folders

| Path | Contents |
|---|---|
| `files/` | Everything added to OpenWrt: scripts in `usr/sbin`, web page and API in `www` |
| `matter/`, `build-matter.sh` | The Matter program (Rust) and its build |
| `board/` | Board description and early-watchdog patch |
| `setup.sh`, `build.sh`, `run-tests.sh` | Start here: toolchains, builds and tests |
| `build-image.sh`, `build-kernel.sh`, `docker/` | What those scripts run inside the containers |
| `tools/` | Check or update a running plug through its web API |
| `installer/` | First install from the original firmware, and its tests |
| `tests/` | Emulator, API and browser tests |
| `docs/` | **[Quirks](docs/QUIRKS.md)**, [tests](docs/TESTING.md), [bootloader](docs/BOOTLOADER.md), [web and API](docs/WEB.md), [Matter](docs/MATTER.md), [development log](docs/STATUS.md) |

## No ready-to-flash image

An image for the real plug contains its owner's Wi-Fi key, MQTT login and password hash. **Never share one you built.** `private/`, `out/`, `dl/` and `*.bin` are ignored by Git for this reason. The GitHub release has only the parts without secrets: the emulator image and the plug's kernel, which can't be flashed on its own.

## Try it without a plug

You need Docker, [Rust with `rustup`](https://rustup.rs), about 8 GB of disk space, and Bash. This builds the firmware and runs it in an emulator with simulated Wi-Fi:

```sh
./setup.sh          # downloads and verifies the toolchains, builds the containers
./build.sh emu      # builds the emulator image
./run-tests.sh      # runs the tests, 3 at a time; or name some: ./run-tests.sh t1 t20
```

## Build for a real plug

**1. Back up the plug first.** Copy `/dev/mtd0ro` to `/dev/mtd3ro` off the plug and compare checksums. Name them `mtd0-u-boot.bin`, `mtd1-u-boot-env.bin`, `mtd2-factory.bin` and `mtd3-firmware.bin`. `factory` holds the Wi-Fi calibration unique to your plug and can't be replaced.

The installer is built from this backup and refuses any plug that doesn't match it. It can't tell whether your bootloader is the one we tested, so compare that yourself with the checksum in the [main README](../README.md#who-made-it-and-which-versions-are-open).

**2. Add your settings** in `private/`:

| File | Contents |
|---|---|
| `wireless.uci` | Output of `uci show wireless` on the original firmware |
| `root_password`, `root_hash` | The new password (8 or more characters) and its `openssl passwd -6` hash |
| `authorized_key.pub` | Your SSH public key |
| `plug-mqtt.conf` | MQTT settings, as in [`plug-mqtt.conf.example`](../stock-firmware-mqtt/plug-mqtt.conf.example) |

**3. Build and run every test:**

```sh
python3 make-private.py
export BACKUP=/path/to/your/backup
./build.sh plug && ./build.sh installer && ./run-tests.sh
```

**Don't flash OpenWrt's standard kernel format.** This bootloader unpacks it over its own input and fails. `build-kernel.sh` avoids that, and the `loader` test checks it.

## Installing

`installer/plug-install.sh` has three steps, meant to be run in this order:

1. `check` only reads, and confirms the plug is supported.
2. `rehearse` puts junk in slot B and proves that the plug returns to the original firmware by itself.
3. `install <image>` writes slot B as a trial. Log in and run `plug-confirm` within 15 minutes to keep it.

The last two cut power to whatever is plugged in. Have a 3.3 V serial adapter available, and only connect it with the plug **out of the wall**. Later updates go through the web page.
