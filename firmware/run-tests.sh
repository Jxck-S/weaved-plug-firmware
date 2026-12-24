#!/bin/bash
# run-tests.sh [test ...]: run tests in the emulator, several at a time (JOBS, default 3). Logs go to out/tests/.
# With no names it runs everything possible: more tests need "build.sh plug" and BACKUP=<folder with your mtd*.bin files>.
set -uo pipefail
cd "$(dirname "$0")"; VOL=${VOL:-weavedfw}; JOBS=${JOBS:-3}; mkdir -p out/tests; L=$PWD/out/tests; rm -f "$L"/*.txt
D=(docker run --rm -v "$VOL":/w:ro -v "$PWD":/p:ro -v "$PWD/dl/bb":/bb:ro); [ -n "${BACKUP:-}" ] && D+=(-v "$BACKUP":/b:ro)
has() { docker run --rm -v "$VOL":/w:ro debian:trixie-slim test -e "$1"; }
if [ $# -gt 0 ]; then T=("$@"); else
	T=(t1 t2 t3 t4 t6 t7 t8 t9 t10 t11 t14 t20 t21 t22 t24 t25 t29 t32)
	P=; has /w/out/plug/kernel.uimage && P=1
	[ -n "$P" ] && T+=(image loader t13)
	[ -n "${BACKUP:-}" ] && T+=(t5)
	[ -n "$P" ] && [ -n "${BACKUP:-}" ] && T+=(t12 t23 t26 t27)
	[ -n "$P" ] && [ -n "${BACKUP:-}" ] && has /w/out/inst/slotb-test && T+=(i-install i-rehearse i-lowmem i-badimage i-badkernel i-otherimage i-short i-stall i-badheader i-writer i-slota i-bootstate i-envcrc i-rehearsegood)
fi
one() {
	case $1 in
	image) "${D[@]}" plugqemu bash /p/tests/verify-image.sh ;;
	loader) "${D[@]}" plugqemu bash /p/test-boot.sh /w/out/plug/kernel.uimage /w/out/plug/k.raw ;;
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
for t in "${T[@]}"; do while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do sleep 1; done; one "$t" & done | tee "$L/summary"
wait; ! grep -q PROBLEM "$L/summary"
