# Development log

**Current: 0.3.0, see the last entry. 0.2.2 is the flashed image, installed on the real plug and permanent since 2026-12-24.** The original Weaved firmware is still in slot A. Newest entries are at the bottom, and older ones describe the state at that time. For what we learned, read [QUIRKS.md](QUIRKS.md).

## INSTALLED 2026-12-23: 0.1.2 runs from slot B, confirmed permanent (bootstate 2). Old Weaved firmware is still in slot A.
Proven on the real plug: rollback rehearsal, Wi-Fi, hotspot start and return, MQTT/HA, relay, flash, watchdog running, restart.
Not proven on the real plug: physical button, joining the hotspot from a phone, watchdog firing, restoring relay ON after a restart.
Next: updater that uses a trial boot from slot B (slotb.c only runs on the old firmware), then the web UI.

## Status, 2026-12-23: image 0.1.2 and installer built and tested in emulation. (history below)
- Image: `build-image.sh plug|emu`; checks `tests/verify-image.sh`, `test-boot.sh`, scenarios `tests/run.sh t1..t14`.
- Installer: `installer/slotb.c` (static tool on the plug), `installer/plug-install.sh check|rehearse|install` (Mac side).
  Tests: `installer/tests/run.py <case>` on OpenWrt 14.07's own 3.10.49 kernel with the plug's real backup;
  `installer/tests/uboot.py` runs the real bootloader code.
- Boot settings are unlocked by setting MTD_WRITEABLE in the kernel's mtd_info through /dev/mem; sysfs must confirm it. Gone after reboot.
- The plug's kernel has NO magic sysrq (the emulator's does): never depend on it. "/" must be remounted read-only before /overlay.
- The image is streamed, never stored in RAM. It is checksummed from flash before the boot setting is touched.
- `private/` and `out/` hold secrets. Never publish them.
## Rules
- After plug-confirm (bootstate 2) a corrupt slot B retries forever with no fallback. Updates must use a trial boot (3). Plain sysupgrade is blocked.
- After a rollback the old firmware may erase slot B over time; write the image again before another try.
## Order on the real plug (ask the user before each)
1. check (changes nothing)  2. rehearse (junk in B, must come back on A)  3. install, then `plug-confirm` within 15 min
## Only the real plug can prove
Wi-Fi, flash and watchdog drivers, relay/LED/button pins, the /dev/mem unlock on Weaved's own kernel build, a real bootloader rollback.

## 2026-12-24: 0.2.2 installed and permanent (web page + REST API)
Installed through its own web update. Verified on the plug: web login, API keys, Wi-Fi scan, MQTT, Home Assistant, SSH, clean restarts.
Lessons from the real hardware (the emulator is too fast to show these):
- **Update handover:** with a 4.4 MB image in RAM, procd's image check took over 30 s and the watchdog reset the plug. `plug-update` stops services first and sets the watchdog to 100 s.
- **Boot order:** received Wi-Fi frames piled up in RAM (about 6 MB) while services were starting, and wpa_supplicant was OOM-killed. `plug-net` now connects first, then starts MQTT, web and ntpd one by one (`rest_up`). Do not enable those in rc.d.
- `sysupgrade` can return an error although the installer took over; never disarm the trial after calling it.
Not proven on the plug: button, phone on the hotspot, static IP, restoring ON after a restart, watchdog after a freeze.

## 2026-12-24: page update after 0.2.2
Tabs change in place on phones, and a GitHub link was added. Copied to the plug as a single file, so it still reports 0.2.2. "Reset settings" brings back the older page until the next image.

## 2026-12-24: 0.3.0 adds Matter
Copied to the real plug as files over 0.2.2, without flashing, so "Reset settings" goes back to 0.2.2. It runs there with about 2 MB of memory, and Home Assistant discovers it over IPv6. Paired there with Home Assistant (Matter Server 9.4.0) in 4 s, after turning on that add-on's `enable_test_net_dcl` option. Paired in the emulator with python-matter-server 8.1.2. See [MATTER.md](MATTER.md).
