#!/bin/bash
# build-kernel.sh <dtb> <out.bin>: official vmlinux + dtb -> lzma -> ramips lzma-loader -> uImage (none)
set -e
K=$(ls -d /w/ib/build_dir/target-*/linux-ramips_rt305x); W=$(mktemp -d)
export STAGING_DIR=/w/sdk/staging_dir PATH=$(ls -d /w/sdk/staging_dir/toolchain-*/bin):/w/ib/staging_dir/host/bin:$PATH
cat $K/vmlinux "$1" > $W/k.raw; lzma e $W/k.raw -lc1 -lp2 -pb2 $W/k.lzma >/dev/null 2>&1
cp -r /o/target/linux/ramips/image/lzma-loader/src $W/src
# WDT=1: start the chip watchdog (about 107 s) before unpacking, so a hang in early boot still resets the plug
[ -n "$WDT" ] && patch -s -d $W/src -p1 < /p/board/loader-watchdog.patch
make -s -C $W/src CROSS_COMPILE=mipsel-openwrt-linux-musl- LZMA_TEXT_START=0x81800000 LOADADDR=0x80000000 LOADER_DATA=$W/k.lzma \
  BOARD= PLATFORM=ralink SUBTARGET=rt305x CACHE_FLAGS=-DCONFIG_CACHELINE_SIZE=32 loader.bin >/dev/null
mkimage -A mips -O linux -T kernel -C none -a 0x80000000 -e 0x80000000 -n "${NAME:-MIPS OpenWrt Linux-6.12.122}" -d $W/src/loader.bin "$2" >/dev/null
[ -n "$KEEP" ] && cp $W/k.raw $W/src/loader.bin "$KEEP"/; rm -rf $W
