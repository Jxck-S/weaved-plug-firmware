# What this plug's bootloader does (from disassembling our own flash backup)

- U-Boot 1.1.3, environment at 0x30000, 0x1000 bytes, CRC32. A bad environment makes it set `bootstate=0` and boot slot A.
- `bootstate`: 0 = slot A (0x050000), 1 = trying A, 2 = slot B (0x7c0000), 3 = trying B.
- State 3: if `check_boot` is 0 or unset it sets `check_boot=1`, saves, and boots B. If the next boot still finds state 3
  with `check_boot=1`, it goes back to `bootstate=0` and boots A. The new firmware confirms itself by setting `bootstate=2`.
- A failed image in state 0 only resets and retries. There is no fallback from state 0.
- It copies the image to 0x80300000, then unpacks LZMA to 0x80000000. The 25.12.7 kernel (6.45 MB) overwrites its own
  input after about 4.75 MB. NEVER use a plain `uImage lzma` kernel here; use the lzma-loader (`build-kernel.sh`).
- The old firmware's settings (jffs2) use blocks 0xd70000, 0xe90000, 0xf10000 and 0xfc0000, all inside slot B.
  They must be moved below 0x7c0000 before slot B is written.
- u-boot-env is read-only from the old firmware. `installer/slotb.c` unlocks it in the kernel's memory, see [QUIRKS.md](QUIRKS.md).
- Function addresses in RAM, used by `installer/tests/uboot*.py` (gp = 0x8021a740): getenv 0x8020c7e0, setenv 0x8020c718, saveenv 0x8020f4d0, printf 0x8020d09c, reset 0x80214f40, flash read 0x80207600, boot choice 0x80209eb4, bad-image handler 0x80209650.
