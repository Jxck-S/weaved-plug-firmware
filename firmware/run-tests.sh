#!/bin/bash
# run-tests.sh [test ...]: run tests in the emulator, several at a time (JOBS, default 3). Logs go to out/tests/.
# "ui" drives the web page in a real browser (needs Node 22+ and Chrome; set CHROME if it is not found).
# With no names it runs everything possible: more tests need "build.sh plug" and BACKUP=<folder with your mtd*.bin files>.
set -uo pipefail
cd "$(dirname "$0")"; VOL=${VOL:-weavedfw}; JOBS=${JOBS:-3}; mkdir -p out/tests; L=$PWD/out/tests; rm -f "$L"/*.txt
D=(docker run --rm -v "$VOL":/w:ro -v "$PWD":/p:ro -v "$PWD/dl/bb":/bb:ro); [ -n "${BACKUP:-}" ] && D+=(-v "$BACKUP":/b:ro)
has() { docker run --rm -v "$VOL":/w:ro debian:trixie-slim test -e "$1"; }
chrome() { for c in "${CHROME:-}" "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" "$(command -v google-chrome)" "$(command -v chromium)"; do [ -x "$c" ] && { echo "$c"; return; }; done; }
ui() { # the emulated plug runs in a container, the browser on this computer
	local n=plugui$$ w c=; w=$(mktemp -d)
	docker run --rm --name $n -e LIMIT=560 -e UITIME=500 -p 127.0.0.1:18080:8080 -v "$VOL":/w:ro -v "$PWD":/p:ro plugqemu bash /p/tests/run.sh t28 > "$w/vm" 2>&1 &
	"$(chrome)" --headless=new --remote-debugging-port=19222 --user-data-dir="$w/profile" --no-first-run about:blank >/dev/null 2>&1 & c=$!
	for _ in $(seq 120); do grep -q '^UIREADY' "$w/vm" && break; sleep 1; done
	node tests/ui_test.mjs http://127.0.0.1:18080 19222 "$L"; docker kill $n >/dev/null; kill $c
	[ "$(docker run --rm -v "$L":/l:ro plugmatter zbarimg -q --raw /l/real-matter.png)" = "$(cat "$L/matter-qr.txt")" ] && echo "PASS ui: the QR code in the screenshot scans" || echo "FAIL ui: the QR code in the screenshot scans"
	 sleep 1; rm -rf "$w"
}
if [ $# -gt 0 ]; then T=("$@"); else
	T=(t1 t2 t3 t4 t6 t7 t8 t9 t10 t11 t14 t20 t21 t22 t24 t25 t29 t32 matter-pair matter-share matter-lowmem matter-slow matter-secure)
	P=; has /w/out/plug/kernel.uimage && P=1
	[ -n "$P" ] && T+=(image loader t13)
	[ -n "$(chrome)" ] && command -v node >/dev/null && T+=(ui)
	[ -n "${BACKUP:-}" ] && T+=(t5 boot-rules)
	[ -n "$P" ] && [ -n "${BACKUP:-}" ] && T+=(t12 t23 t26 t27 boot-junk boot-empty boot-damaged boot-real)
	[ -n "$P" ] && [ -n "${BACKUP:-}" ] && has /w/out/inst/slotb-test && T+=(i-install i-rehearse i-lowmem i-badimage i-badkernel i-otherimage i-short i-stall i-badheader i-writer i-slota i-bootstate i-envcrc i-rehearsegood i-cut1 i-cut2 i-cut3 i-cut4 i-cut5 i-cut6)
fi
one() {
	case $1 in
	matter-*) docker run --rm --cap-add NET_ADMIN --cap-add SYS_ADMIN --security-opt apparmor=unconfined --device /dev/net/tun --sysctl net.ipv6.conf.all.disable_ipv6=0 --sysctl net.ipv6.conf.default.disable_ipv6=0 -v "$VOL":/w:ro -v "$PWD":/p:ro plugmatter bash /p/tests/matter.sh "${1#matter-}" ;;
	image) "${D[@]}" plugqemu bash /p/tests/verify-image.sh ;;
	loader) "${D[@]}" plugqemu bash /p/test-boot.sh /w/out/plug/kernel.uimage /w/out/plug/k.raw ;;
	ui) ui ;;
	boot-rules) "${D[@]}" plugqemu bash /p/installer/tests/uboot.sh uboot.py ;;
	boot-*) "${D[@]}" -e CASE="${1#boot-}" plugqemu bash /p/installer/tests/uboot.sh uboot_image.py ;;
	i-*) "${D[@]}" plugqemu bash /p/installer/tests/case.sh "${1#i-}" ;;
	t2) "${D[@]}" -e LIMIT=230 plugqemu bash /p/tests/run.sh t2 ;;
	t11) "${D[@]}" -e MEM=32 plugqemu bash /p/tests/run.sh t11 ;;
	t27) "${D[@]}" -e MEM=96 -e LIMIT=300 plugqemu bash /p/tests/run.sh t27 ;;
	t26) "${D[@]}" -e MEM=36 plugqemu bash /p/tests/run.sh t26 ;;
	*) "${D[@]}" plugqemu bash /p/tests/run.sh "$1" ;;
	esac > "$L/$1.txt" 2>&1
	local p f; p=$(grep -cE '^PASS|RESULT: kernel in RAM matches' "$L/$1.txt"); f=$(grep -cE '^FAIL|RESULT: FAILED' "$L/$1.txt")
	[ "$1" = t4 ] && [ "$f" = 0 ] && p=$(grep -c 'VM exited' "$L/t4.txt") # passes when the unconfirmed plug reboots itself
	if [ "$p" = 0 ] || [ "$f" != 0 ]; then echo "PROBLEM $1: $p passed, $f failed, see out/tests/$1.txt"; else echo "ok $1: $p passed"; fi
}
{
	for t in "${T[@]}"; do [ "$t" = ui ] && continue; while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do sleep 1; done; one "$t" & done; wait
	for t in "${T[@]}"; do [ "$t" = ui ] && one ui; done # alone: a busy computer makes the browser test fail
} | tee "$L/summary"
! grep -q PROBLEM "$L/summary"
