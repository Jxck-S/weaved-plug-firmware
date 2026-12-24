#!/bin/bash
# build.sh emu        test image for the emulator, no private settings needed
# build.sh plug       image for the real plug, needs private/ (see README). CONTAINS YOUR PASSWORDS
# build.sh installer  first-install tool, needs BACKUP=<folder with your mtd*.bin files>
set -euo pipefail
cd "$(dirname "$0")"; VOL=${VOL:-weavedfw}; K=${1:-}; mkdir -p out
D=(docker run --rm --platform linux/amd64 -v "$VOL":/w -v "$PWD":/p:ro -v "$PWD/tests":/t:ro -v "$PWD/dl/openwrt":/o:ro)
case $K in emu|plug) [ -n "$(find matter build-matter.sh -newer out/matter/plug-matter 2>&1 | head -1)" ] && ./build-matter.sh ;; esac
case $K in
emu|plug) "${D[@]}" plugbuild bash /p/build-image.sh "$K" ;;
installer) "${D[@]}" -v "${BACKUP:?set BACKUP}":/b:ro plugbuild bash /p/installer/build.sh ;;
*) sed -n 2,4p "$0"; exit 1 ;;
esac
umask 077; V=$(cut -d- -f1 files/etc/plug/version); G=$(id -u):$(id -g)
case $K in
emu) S='/w/out/emu/bin/.' T=out/emu ;;
plug) S='/w/out/plug/bin/*sysupgrade.bin' T=out/weaved-plug-$V.bin ;;
installer) S='/w/out/inst/slotb' T=out/slotb ;;
esac
docker run --rm -v "$VOL":/w:ro -v "$PWD/out":/out debian:trixie-slim sh -c "cp -r $S /$T && chown -R $G /$T"
echo "Built firmware/$T"
