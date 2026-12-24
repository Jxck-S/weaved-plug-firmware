# Quirks: what this plug and its tools do that you wouldn't expect

Each of these cost us time or nearly caused a problem. "Seen" means on the real plug, "emulated" means in the emulator, and "read" means worked out from code.

## Bootloader (U-Boot 1.1.3, Ralink, 2012)

- **A normal OpenWrt kernel would brick it** (emulated). It copies the image to `0x80300000` and unpacks it to `0x80000000`. A 6.45 MB kernel overwrites its own compressed data after about 4.75 MB. `build-kernel.sh` uses OpenWrt's `lzma-loader` linked at `0x81800000` instead.
- **Two slots, one try** (seen). `bootstate=3 check_boot=0` tries slot B once, then returns to slot A. `bootstate=2` is permanent.
- **Permanent means no safety net** (emulated). If a confirmed slot B is later corrupted, the bootloader retries it forever. Updates must always go back to a one-time trial first, which is why plain `sysupgrade` is blocked.
- **A blank or corrupt settings block is safe** (emulated). The bootloader falls back to slot A.

## The original firmware (OpenWrt 14.07, Linux 3.10.49)

- **Its settings sit inside slot B.** The jffs2 blocks at `0xd70000`, `0xe90000`, `0xf10000` and `0xfc0000` on our plug had to be moved below `0x7c0000` first, or a rollback would have lost its Wi-Fi. Yours may differ, so the installer looks for them.
- **The boot settings are read-only.** The lock is one flag (`MTD_WRITEABLE`) in the kernel's memory. The installer finds it through `/dev/mem`, clears it, and requires sysfs to agree. It returns at the next restart.
- **`/` keeps `/overlay` open**, so `/` must be made read-only first and restored last.
- **No magic SysRq** in its kernel, though the emulator's has it. Never rely on it for a restart.
- **Too little RAM to hold an image.** The installer streams it straight to flash, then checks what was really written.
- **After a rollback it may slowly erase slot B**, because it thinks that space is its own. Write the image again before another try.
- **SSH needs old algorithms:** `-o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa`.
- **The cloud programs can come back.** Its Wi-Fi scripts restart them, so disabling the services isn't enough.

## The new firmware on 32 MB of RAM

- **Start order matters** (seen). Received Wi-Fi frames took about 6 MB while services were starting, and the kernel killed `wpa_supplicant`. The plug was offline for 9 minutes. `plug-net` now connects first, then starts MQTT, web and the clock one at a time. Don't enable those in `rc.d`.
- **Updates can trip the watchdog** (seen). With a 4.4 MB image in RAM, the final check took over 30 seconds and the plug reset itself. `plug-update` stops services first and raises the watchdog to 100 seconds.
- **`sysupgrade` can report failure after it has taken over.** Never cancel the rollback once it has been called.
- **The watchdog starts before Linux** (emulated). `board/loader-watchdog.patch` starts it at about 107 seconds, so a hang while unpacking also resets the plug.
- **A failed update returns to Weaved's firmware**, not to the last version of this one.
- **Write a line ending to the relay file.** The shell's `read` treats a last line without one as an error, so the scripts would see no state.
- **The relay is set up as an LED** with `default-state = "keep"`, so the driver doesn't pulse it at startup.
- **OpenWrt's own services would fight ours.** `network`, `wpad`, `dnsmasq`, `uhttpd` and a few others are disabled in `build-image.sh`.
- **The web server hides custom headers from the API**, so it checks the content type and `Origin` instead.
- **Lines marked `daemon.err udhcpc` are not errors.** That program logs everything at that level.

## Build

- **The board isn't in OpenWrt.** `build-image.sh` adds it to the Image Builder by editing `rt305x.mk`, `.targetinfo` and `.config`, using the Omnima MiniEMBPlug as the pattern.
- **The kernel is OpenWrt's own binary.** Only the board description and loader are built here, so the official kernel modules still fit.
- **The toolchain runs as `linux/amd64`**, so it is slower on Apple Silicon.
- **The script language `ucode` has no `do … while`**, and one syntax error stops the whole web API. `build-image.sh` now compiles the API and refuses a broken one.
- **Rust has no ready-made standard library for this chip**, so `build-matter.sh` builds it with a pinned nightly compiler. Its linker script must have a name ending in `gcc`, or Rust passes the wrong options.
- **Use a Docker volume for the workspace.** macOS folders usually ignore upper and lower case, which OpenWrt builds don't cope with.
- **Files must belong to root** in the image. The script copies and fixes them, so permissions on your computer don't matter.

## Emulator

- **It isn't the plug.** It is QEMU's `malta` board running the same OpenWrt version and scripts, with simulated Wi-Fi (`mac80211_hwsim`). It can't test the real radio, flash chip, pins or watchdog.
- **It is much faster than the plug**, so it hid both memory problems above. Use `MEM=32` or `MEM=36` to get closer.
- **Only the bootloader tests run the plug's own code.** They load it from your backup and replace just the settings, console, flash-read and reset calls.
- **Tests are timing-sensitive.** Too many at once causes false failures. If one fails, run it alone before believing it.
- **It forgets its settings when it restarts.** The Matter tests save `/etc/plug` to a spare disk first and restore it after.
- **Matter tests need their own network.** The emulator's usual network carries no multicast, so `tests/matter.sh` bridges the simulated access point to the test container.
- **The Matter Server crashes without a `/data` folder**, and two of them can't share one.
- **`t4` passes when the emulated plug restarts itself.**
- **The installer tests use an old kernel**, 3.10.49, the same version as the original firmware.
