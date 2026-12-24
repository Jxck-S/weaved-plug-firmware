#!/bin/bash
# setup.sh: download and verify the toolchains, build the containers, fill the Docker volume. Safe to run again.
# Needs Docker, git, curl, rustup (for Matter) and about 8 GB. VOL picks another volume name.
set -euo pipefail
cd "$(dirname "$0")"; VOL=${VOL:-weavedfw}; mkdir -p dl/malta dl/bb
N=https://downloads.openwrt.org/releases/25.12.7/targets; O=https://archive.openwrt.org/barrier_breaker/14.07/malta/le
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }
get() { # folder sha256 url
	local f=$1/${3##*/}
	[ -f "$f" ] && [ "$(sha "$f")" = "$2" ] && return
	echo "downloading ${3##*/}"; curl -fsSL --retry 3 -o "$f.part" "$3"
	[ "$(sha "$f.part")" = "$2" ] || { echo "WRONG CHECKSUM: $3"; rm -f "$f.part"; return 1; }
	mv "$f.part" "$f"
}
J=()
get dl 9ffa2a6ee14841eee18755dcd913421eba79bddd6e7890d6a5c667aff07326aa $N/ramips/rt305x/openwrt-imagebuilder-25.12.7-ramips-rt305x.Linux-x86_64.tar.zst & J+=($!)
get dl adb86e5c22c853b7a1ab04b4e0b5d3309e5990ea6a7f38d959ba964a05f2a4a7 $N/ramips/rt305x/openwrt-sdk-25.12.7-ramips-rt305x_gcc-14.3.0_musl.Linux-x86_64.tar.zst & J+=($!)
get dl/malta 15754f700615a41056d7024cd1375d4a0e1452b5122bbec777906ff507aafd07 $N/malta/le/openwrt-imagebuilder-25.12.7-malta-le.Linux-x86_64.tar.zst & J+=($!)
# OpenWrt 14.07's kernel 3.10.49, the same version as the original firmware, for the installer tests
get dl/bb eb8d3e30d6186c1c0363838302dbf9880523bc9fddde344a6c415f76786ed1a4 $O/openwrt-malta-le-vmlinux-initramfs.elf & J+=($!)
get dl/bb 19c616f4cdae5d3f0a1524921f7b4d55153042f0e04dff0daf183f2b9ab7549c $O/packages/base/kmod-ata-core_3.10.49-1_malta_mipsel.ipk & J+=($!)
get dl/bb 7a64b62b880390b41330473bd6dbd830aea69b203f6c4ca1154e3c12dc0df6b6 $O/packages/base/kmod-ata-piix_3.10.49-1_malta_mipsel.ipk & J+=($!)
get dl/bb 2a7ae18ac9029ceb20b00fd91044479bcf2db257fab2b2964f62e151bd1b6add $O/packages/base/kmod-block2mtd_3.10.49-1_malta_mipsel.ipk & J+=($!)
get dl/bb d674ba9878eb1b0bedaef012ae8a5ccdbcb91f6357351f420850f4d5e2d7b18b $O/packages/base/kmod-scsi-core_3.10.49-1_malta_mipsel.ipk & J+=($!)
[ -d dl/openwrt ] || { git clone -q --depth 1 -b v25.12.7 https://github.com/openwrt/openwrt dl/openwrt.part && mv dl/openwrt.part dl/openwrt; } & J+=($!)
docker build -q --platform linux/amd64 -t plugbuild -f docker/build.Dockerfile docker & J+=($!)
docker build -q -t plugqemu -f docker/qemu.Dockerfile docker & J+=($!)
for j in "${J[@]}"; do wait "$j"; done
docker build -q -t plugmatter -f docker/matter.Dockerfile docker # needs plugqemu
docker volume create "$VOL" >/dev/null
docker run --rm --platform linux/amd64 -v "$VOL":/w -v "$PWD":/p:ro plugbuild bash -ec '
	u() { [ -f /w/$1/.ok ] || { rm -rf /w/$1; mkdir -p /w/$1; tar --zstd -xf $2 -C /w/$1 --strip-components=1; touch /w/$1/.ok; }; }
	u ib /p/dl/openwrt-imagebuilder-*.tar.zst & a=$!; u sdk /p/dl/openwrt-sdk-*.tar.zst & b=$!; u mib /p/dl/malta/openwrt-imagebuilder-*.tar.zst & c=$!; wait $a; wait $b; wait $c
	mkdir -p /w/out/tools; export STAGING_DIR=/w/sdk/staging_dir
	$(ls /w/sdk/staging_dir/toolchain-*/bin/mipsel-openwrt-linux-musl-gcc) -static -Os -o /w/out/tools/newns /p/tests/newns.c'
echo "Setup complete. Next: ./build.sh emu && ./run-tests.sh"
