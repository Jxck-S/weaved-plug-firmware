#!/bin/bash
# needs /b = backup folder. Output /w/out/inst/{slotb,slotb-test}
set -e; export STAGING_DIR=/w/sdk/staging_dir; CC=$(ls -d /w/sdk/staging_dir/toolchain-*/bin)/mipsel-openwrt-linux-musl-gcc; mkdir -p /w/out/inst
D=$(python3 -c "
import zlib;print('-DCRC_UBOOT=0x%xu -DCRC_SLOTA=0x%xu'%(zlib.crc32(open('/b/mtd0-u-boot.bin','rb').read()),zlib.crc32(open('/b/mtd3-firmware.bin','rb').read()[:0x53b724])))")
for t in "slotb" "slotb-test -DTEST"; do set -- $t; $CC -Os -Wall -Wextra -static -s $D $2 -o /w/out/inst/$1 /p/installer/slotb.c; done; ls -la /w/out/inst; echo $D
