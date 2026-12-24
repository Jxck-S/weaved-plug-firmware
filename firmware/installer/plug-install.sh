#!/bin/bash
# plug-install.sh check | rehearse | install <image>
# Runs on the Mac. "check" changes nothing. The other two write slot B, reboot the plug (cutting power to its load),
# and ask for a typed confirmation first. PLUG_SSH must be the ssh command that logs in as root on the plug.
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd); TOOL=${SLOTB:-$D/../out/slotb}; MODE=${1:-}; : "${PLUG_SSH:?set PLUG_SSH}"
md5() { openssl dgst -md5 -r | cut -d' ' -f1; }
crc() { python3 -I -c 'import sys,zlib;print("%08x"%zlib.crc32(open(sys.argv[1],"rb").read()))' "$1"; }
r() { $PLUG_SSH "$@"; }
case $MODE in check) ;; rehearse) F=$(mktemp); trap 'rm -f "$F"' EXIT; python3 -I -c 'import sys;sys.stdout.buffer.write(b"NOT FIRMWARE: rollback rehearsal. "*6000)' > "$F" ;;
install) F=${2:?image file}; [ -f "$F" ] ;; *) sed -n 2,4p "$0"; exit 1 ;; esac
r 'cat > /tmp/slotb && chmod 755 /tmp/slotb' < "$TOOL"
[ "$(r 'md5sum /tmp/slotb' < /dev/null | cut -d' ' -f1)" = "$(md5 < "$TOOL")" ] || { echo "tool did not copy correctly"; exit 1; }
r '/tmp/slotb check' < /dev/null
[ "$MODE" = check ] && exit 0
read -r -p "This reboots the plug and cuts power to whatever is plugged in. Type YES to $MODE: " a; [ "$a" = YES ] || { echo "Cancelled, nothing changed."; exit 1; }
r 'for s in plug-mqtt uhttpd; do [ -x /etc/init.d/$s ] && /etc/init.d/$s stop; done; sync; true' < /dev/null
r "/tmp/slotb $MODE $(wc -c < "$F" | tr -d ' ') $(crc "$F")" < "$F"
