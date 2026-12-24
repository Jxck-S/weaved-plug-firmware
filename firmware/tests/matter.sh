#!/bin/bash
# matter.sh <pair|share|lowmem|slow|secure>: the emulated plug on a bridged Wi-Fi network, with Home Assistant's Matter Server as the controller
n=$1; W=/tmp/mt; mkdir -p $W/a $W/b
mkdir -p /tmp/chip; ip tuntap add tap0 mode tap; ip addr add 10.99.0.2/24 dev tap0; ip link set tap0 up
printf 'listener 1883 0.0.0.0\nallow_anonymous true\n' > $W/m.conf; mosquitto -c $W/m.conf -d >/dev/null 2>&1
cp /w/out/tools/newns $W/ns.img; truncate -s 1M $W/ns.img; cat /p/tests/lib.sh /p/tests/matter-guest.sh > $W/g.sh
truncate -s 1M $W/keep.img
export QARGS="-drive file=$W/ns.img,format=raw,if=ide,index=2 -drive file=$W/keep.img,format=raw,if=ide,index=3" NIC="tap,ifname=tap0,model=pcnet,script=no,downscript=no" REBOOT=1; M=64
[ $n = lowmem ] && M=37 # leaves the same total as the real plug
python3 /p/tests/vm.py $M $W/g.sh ${LIMIT:-600} > $W/vm.log 2>&1 & V=$!
s() { unshare -m sh -c 'mount -t tmpfs none /data; mount -t tmpfs none /tmp/chip; exec "$@"' - env TMPDIR=/tmp/chip /v/bin/matter-server --storage-path $W/$1 --paa-root-cert-dir /creds --port $2 --fabricid $3 --vendorid 65521 --primary-interface tap0 --enable-test-net-dcl > $W/$1.log 2>&1 & }
s a 5580 1; [ $n = share ] && s b 5581 2
/v/bin/python /p/tests/matter_test.py $n; kill $V 2>/dev/null
grep -E '^(PASS|FAIL)|restarted|panic|Out of memory|oom' $W/vm.log
[ -n "$DEBUG" ] && { echo "--- vm"; grep -vE '^\[ *[0-9.]+\]' $W/vm.log | tail -40; echo "--- server"; grep -v "certificate" $W/a.log | tail -40; }; true
